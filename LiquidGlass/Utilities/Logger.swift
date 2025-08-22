import Foundation
import os.log

final class Logger {
    static let shared = Logger()
    
    private let subsystem = Bundle.main.bundleIdentifier ?? "com.liquidglass.app"
    private let logQueue = DispatchQueue(label: "com.liquidglass.logger", qos: .utility)
    private var logFileURL: URL?
    
    enum LogLevel: String {
        case debug = "DEBUG"
        case info = "INFO"
        case warning = "WARNING"
        case error = "ERROR"
        case critical = "CRITICAL"
        
        var osLogType: OSLogType {
            switch self {
            case .debug:
                return .debug
            case .info:
                return .info
            case .warning:
                return .default
            case .error:
                return .error
            case .critical:
                return .fault
            }
        }
        
        var emoji: String {
            switch self {
            case .debug:
                return "🔍"
            case .info:
                return "ℹ️"
            case .warning:
                return "⚠️"
            case .error:
                return "❌"
            case .critical:
                return "🔥"
            }
        }
    }
    
    private init() {
        setupLogFile()
    }
    
    private func setupLogFile() {
        guard Constants.Debug.isDebugMode else { return }
        
        let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first
        let logsDirectory = documentsPath?.appendingPathComponent("LiquidGlass/Logs")
        
        if let logsDirectory = logsDirectory {
            try? FileManager.default.createDirectory(at: logsDirectory, withIntermediateDirectories: true)
            
            let dateFormatter = DateFormatter()
            dateFormatter.dateFormat = "yyyy-MM-dd_HH-mm-ss"
            let fileName = "liquidglass_\(dateFormatter.string(from: Date())).log"
            
            logFileURL = logsDirectory.appendingPathComponent(fileName)
        }
    }
    
    func log(_ message: String, level: LogLevel = .info, file: String = #file, function: String = #function, line: Int = #line) {
        guard shouldLog(level: level) else { return }
        
        let fileName = URL(fileURLWithPath: file).lastPathComponent
        let category = "\(fileName):\(line)"
        
        let osLog = OSLog(subsystem: subsystem, category: category)
        let logMessage = formatMessage(message, level: level, function: function)
        
        os_log("%{public}@", log: osLog, type: level.osLogType, logMessage)
        
        if Constants.Debug.isDebugMode {
            writeToFile(logMessage, level: level, category: category)
        }
        
        #if DEBUG
        if Constants.Debug.verboseLogging {
            print("\(level.emoji) [\(level.rawValue)] \(category) - \(function): \(message)")
        }
        #endif
    }
    
    func logData(_ data: Data, label: String, level: LogLevel = .debug) {
        guard shouldLog(level: level) else { return }
        
        let sizeInKB = Double(data.count) / 1024.0
        let preview = data.prefix(100)
        let hexString = preview.map { String(format: "%02x", $0) }.joined(separator: " ")
        
        log("\(label) - Size: \(String(format: "%.2f", sizeInKB)) KB, Preview: \(hexString)", level: level)
    }
    
    func logError(_ error: Error, context: String? = nil, level: LogLevel = .error) {
        var message = "Error: \(error.localizedDescription)"
        
        if let context = context {
            message = "\(context) - \(message)"
        }
        
        if let nsError = error as NSError? {
            message += "\nDomain: \(nsError.domain), Code: \(nsError.code)"
            
            if !nsError.userInfo.isEmpty {
                message += "\nUser Info: \(nsError.userInfo)"
            }
        }
        
        log(message, level: level)
    }
    
    func logNetworkRequest(url: URL, method: String = "GET", headers: [String: String]? = nil) {
        guard Constants.Debug.verboseLogging else { return }
        
        var message = "Network Request: \(method) \(url.absoluteString)"
        
        if let headers = headers, !headers.isEmpty {
            let headerString = headers.map { "\($0.key): \($0.value)" }.joined(separator: ", ")
            message += "\nHeaders: \(headerString)"
        }
        
        log(message, level: .debug)
    }
    
    func logNetworkResponse(url: URL, statusCode: Int, responseTime: TimeInterval) {
        guard Constants.Debug.verboseLogging else { return }
        
        let message = "Network Response: \(url.absoluteString)\nStatus: \(statusCode), Time: \(String(format: "%.3f", responseTime))s"
        log(message, level: .debug)
    }
    
    func measureTime<T>(label: String, operation: () throws -> T) rethrows -> T {
        let startTime = CFAbsoluteTimeGetCurrent()
        defer {
            let timeElapsed = CFAbsoluteTimeGetCurrent() - startTime
            log("\(label) completed in \(String(format: "%.3f", timeElapsed)) seconds", level: .debug)
        }
        return try operation()
    }
    
    private func shouldLog(level: LogLevel) -> Bool {
        #if DEBUG
        return true
        #else
        switch level {
        case .debug:
            return Constants.Debug.verboseLogging
        default:
            return true
        }
        #endif
    }
    
    private func formatMessage(_ message: String, level: LogLevel, function: String) -> String {
        let timestamp = DateFormatter.localizedString(from: Date(), dateStyle: .none, timeStyle: .medium)
        return "[\(timestamp)] [\(level.rawValue)] \(function) - \(message)"
    }
    
    private func writeToFile(_ message: String, level: LogLevel, category: String) {
        guard let logFileURL = logFileURL else { return }
        
        logQueue.async {
            let timestamp = ISO8601DateFormatter().string(from: Date())
            let logEntry = "\(timestamp) [\(level.rawValue)] \(category): \(message)\n"
            
            if let data = logEntry.data(using: .utf8) {
                if FileManager.default.fileExists(atPath: logFileURL.path) {
                    if let fileHandle = try? FileHandle(forWritingTo: logFileURL) {
                        fileHandle.seekToEndOfFile()
                        fileHandle.write(data)
                        fileHandle.closeFile()
                    }
                } else {
                    try? data.write(to: logFileURL)
                }
            }
        }
    }
    
    func clearLogs() {
        guard let logFileURL = logFileURL else { return }
        
        logQueue.async {
            try? FileManager.default.removeItem(at: logFileURL)
            self.setupLogFile()
        }
        
        log("Logs cleared", level: .info)
    }
    
    func getLogFileURL() -> URL? {
        return logFileURL
    }
}