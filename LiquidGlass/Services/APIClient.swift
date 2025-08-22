import Foundation

@available(macOS 13.0, *)
public actor APIClient {
    private let session: URLSession
    private let baseURL: URL
    private var retryPolicy: RetryPolicy
    
    public struct RetryPolicy {
        let maxAttempts: Int
        let initialDelay: TimeInterval
        let maxDelay: TimeInterval
        let multiplier: Double
        
        public init(
            maxAttempts: Int = 3,
            initialDelay: TimeInterval = 1.0,
            maxDelay: TimeInterval = 30.0,
            multiplier: Double = 2.0
        ) {
            self.maxAttempts = maxAttempts
            self.initialDelay = initialDelay
            self.maxDelay = maxDelay
            self.multiplier = multiplier
        }
    }
    
    public enum APIError: LocalizedError {
        case invalidURL
        case invalidResponse
        case httpError(statusCode: Int, message: String?)
        case networkError(Error)
        case decodingError(Error)
        case rateLimited(retryAfter: TimeInterval?)
        case unauthorized
        case serverError(String)
        case timeout
        case noData
        
        public var errorDescription: String? {
            switch self {
            case .invalidURL:
                return "Invalid URL"
            case .invalidResponse:
                return "Invalid response from server"
            case .httpError(let code, let message):
                return "HTTP Error \(code): \(message ?? "Unknown error")"
            case .networkError(let error):
                return "Network error: \(error.localizedDescription)"
            case .decodingError(let error):
                return "Failed to decode response: \(error.localizedDescription)"
            case .rateLimited(let retryAfter):
                if let retryAfter = retryAfter {
                    return "Rate limited. Retry after \(Int(retryAfter)) seconds"
                }
                return "Rate limited. Please try again later"
            case .unauthorized:
                return "Unauthorized. Please check your API key"
            case .serverError(let message):
                return "Server error: \(message)"
            case .timeout:
                return "Request timed out"
            case .noData:
                return "No data received from server"
            }
        }
    }
    
    public init(baseURL: URL, session: URLSession? = nil, retryPolicy: RetryPolicy = RetryPolicy()) {
        self.baseURL = baseURL
        self.retryPolicy = retryPolicy
        
        let configuration = URLSessionConfiguration.default
        configuration.timeoutIntervalForRequest = 30
        configuration.timeoutIntervalForResource = 60
        configuration.waitsForConnectivity = true
        
        self.session = session ?? URLSession(configuration: configuration)
    }
    
    public func request<T: Decodable>(
        _ endpoint: String,
        method: HTTPMethod = .get,
        headers: [String: String]? = nil,
        body: Data? = nil,
        responseType: T.Type
    ) async throws -> T {
        let url = baseURL.appendingPathComponent(endpoint)
        return try await executeWithRetry {
            try await self.performRequest(url: url, method: method, headers: headers, body: body, responseType: responseType)
        }
    }
    
    public func requestRaw(
        _ endpoint: String,
        method: HTTPMethod = .get,
        headers: [String: String]? = nil,
        body: Data? = nil
    ) async throws -> (Data, HTTPURLResponse) {
        let url = baseURL.appendingPathComponent(endpoint)
        return try await executeWithRetry {
            try await self.performRawRequest(url: url, method: method, headers: headers, body: body)
        }
    }
    
    private func performRequest<T: Decodable>(
        url: URL,
        method: HTTPMethod,
        headers: [String: String]?,
        body: Data?,
        responseType: T.Type
    ) async throws -> T {
        let (data, _) = try await performRawRequest(url: url, method: method, headers: headers, body: body)
        
        do {
            let decoder = JSONDecoder()
            decoder.keyDecodingStrategy = .convertFromSnakeCase
            return try decoder.decode(T.self, from: data)
        } catch {
            throw APIError.decodingError(error)
        }
    }
    
    private func performRawRequest(
        url: URL,
        method: HTTPMethod,
        headers: [String: String]?,
        body: Data?
    ) async throws -> (Data, HTTPURLResponse) {
        var request = URLRequest(url: url)
        request.httpMethod = method.rawValue
        request.httpBody = body
        
        headers?.forEach { key, value in
            request.setValue(value, forHTTPHeaderField: key)
        }
        
        if body != nil && request.value(forHTTPHeaderField: "Content-Type") == nil {
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }
        
        do {
            let (data, response) = try await session.data(for: request)
            
            guard let httpResponse = response as? HTTPURLResponse else {
                throw APIError.invalidResponse
            }
            
            switch httpResponse.statusCode {
            case 200...299:
                return (data, httpResponse)
                
            case 401:
                throw APIError.unauthorized
                
            case 429:
                let retryAfter = httpResponse.value(forHTTPHeaderField: "Retry-After")
                    .flatMap { Double($0) }
                throw APIError.rateLimited(retryAfter: retryAfter)
                
            case 400...499:
                let errorMessage = try? JSONDecoder().decode(ErrorResponse.self, from: data).error.message
                throw APIError.httpError(statusCode: httpResponse.statusCode, message: errorMessage)
                
            case 500...599:
                let errorMessage = try? JSONDecoder().decode(ErrorResponse.self, from: data).error.message
                throw APIError.serverError(errorMessage ?? "Internal server error")
                
            default:
                throw APIError.httpError(statusCode: httpResponse.statusCode, message: nil)
            }
            
        } catch let error as APIError {
            throw error
        } catch {
            if (error as NSError).code == NSURLErrorTimedOut {
                throw APIError.timeout
            }
            throw APIError.networkError(error)
        }
    }
    
    private func executeWithRetry<T>(
        operation: @Sendable () async throws -> T
    ) async throws -> T {
        var lastError: Error?
        var delay = retryPolicy.initialDelay
        
        for attempt in 0..<retryPolicy.maxAttempts {
            do {
                return try await operation()
            } catch let error as APIError {
                lastError = error
                
                switch error {
                case .rateLimited(let retryAfter):
                    if let retryAfter = retryAfter {
                        delay = min(retryAfter, retryPolicy.maxDelay)
                    }
                case .timeout, .networkError, .serverError:
                    break
                default:
                    throw error
                }
                
                if attempt < retryPolicy.maxAttempts - 1 {
                    try await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
                    delay = min(delay * retryPolicy.multiplier, retryPolicy.maxDelay)
                }
            } catch {
                throw error
            }
        }
        
        throw lastError ?? APIError.networkError(NSError(domain: "APIClient", code: -1))
    }
}

public enum HTTPMethod: String {
    case get = "GET"
    case post = "POST"
    case put = "PUT"
    case delete = "DELETE"
    case patch = "PATCH"
}

struct ErrorResponse: Codable {
    let error: ErrorDetail
    
    struct ErrorDetail: Codable {
        let message: String
        let type: String?
        let code: String?
    }
}