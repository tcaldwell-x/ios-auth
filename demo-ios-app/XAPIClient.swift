//
//  XAPIClient.swift
//  demo-ios-app
//
//  X API v2 client for fetching timeline and user data
//

import Foundation

class XAPIClient {
    static let shared = XAPIClient()
    
    private let baseURL = "https://api.twitter.com/2"
    
    private init() {}
    
    // MARK: - User Timeline
    
    func getUserTimeline(accessToken: String, maxResults: Int = 10, completion: @escaping (Result<TimelineResponse, Error>) -> Void) {
        guard let url = URL(string: "\(baseURL)/tweets/search/recent") else {
            completion(.failure(APIError.invalidURL))
            return
        }
        
        var components = URLComponents(url: url, resolvingAgainstBaseURL: false)
        components?.queryItems = [
            URLQueryItem(name: "query", value: "from:me"),
            URLQueryItem(name: "max_results", value: "\(maxResults)"),
            URLQueryItem(name: "tweet.fields", value: "created_at,author_id,public_metrics"),
            URLQueryItem(name: "expansions", value: "author_id"),
            URLQueryItem(name: "user.fields", value: "name,username,profile_image_url")
        ]
        
        guard let finalURL = components?.url else {
            completion(.failure(APIError.invalidURL))
            return
        }
        
        var request = URLRequest(url: finalURL)
        request.httpMethod = "GET"
        request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        
        URLSession.shared.dataTask(with: request) { data, response, error in
            if let error = error {
                completion(.failure(error))
                return
            }
            
            guard let httpResponse = response as? HTTPURLResponse else {
                completion(.failure(APIError.invalidResponse))
                return
            }
            
            guard (200...299).contains(httpResponse.statusCode) else {
                if let data = data, let jsonString = String(data: data, encoding: .utf8) {
                    print("API Error Response: \(jsonString)")
                }
                completion(.failure(APIError.httpError(statusCode: httpResponse.statusCode)))
                return
            }
            
            guard let data = data else {
                completion(.failure(APIError.noData))
                return
            }
            
            do {
                let decoder = JSONDecoder()
                let timeline = try decoder.decode(TimelineResponse.self, from: data)
                completion(.success(timeline))
            } catch {
                print("Decode error: \(error)")
                if let jsonString = String(data: data, encoding: String.Encoding.utf8) {
                    print("Response: \(jsonString)")
                }
                completion(.failure(error))
            }
        }.resume()
    }
    
    // MARK: - Get Current User
    
    func getCurrentUser(accessToken: String, completion: @escaping (Result<User, Error>) -> Void) {
        guard let url = URL(string: "\(baseURL)/users/me") else {
            completion(.failure(APIError.invalidURL))
            return
        }
        
        var components = URLComponents(url: url, resolvingAgainstBaseURL: false)
        components?.queryItems = [
            URLQueryItem(name: "user.fields", value: "name,username,profile_image_url")
        ]
        
        guard let finalURL = components?.url else {
            completion(.failure(APIError.invalidURL))
            return
        }
        
        var request = URLRequest(url: finalURL)
        request.httpMethod = "GET"
        request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        
        URLSession.shared.dataTask(with: request) { data, response, error in
            if let error = error {
                completion(.failure(error))
                return
            }
            
            guard let httpResponse = response as? HTTPURLResponse else {
                completion(.failure(APIError.invalidResponse))
                return
            }
            
            guard (200...299).contains(httpResponse.statusCode) else {
                if let data = data, let jsonString = String(data: data, encoding: .utf8) {
                    print("API Error Response: \(jsonString)")
                }
                completion(.failure(APIError.httpError(statusCode: httpResponse.statusCode)))
                return
            }
            
            guard let data = data else {
                completion(.failure(APIError.noData))
                return
            }
            
            do {
                let userResponse = try JSONDecoder().decode(UserResponse.self, from: data)
                completion(.success(userResponse.data))
            } catch {
                print("Decode error: \(error)")
                if let jsonString = String(data: data, encoding: .utf8) {
                    print("Response: \(jsonString)")
                }
                completion(.failure(error))
            }
        }.resume()
    }
}

// MARK: - API Models

nonisolated struct TimelineResponse: Codable {
    let data: [Tweet]?
    let includes: TimelineIncludes?
    let meta: TimelineMeta?
}

nonisolated struct TimelineIncludes: Codable {
    let users: [User]?
}

nonisolated struct TimelineMeta: Codable {
    let resultCount: Int?
    let nextToken: String?
    
    enum CodingKeys: String, CodingKey {
        case resultCount = "result_count"
        case nextToken = "next_token"
    }
}

nonisolated struct Tweet: Codable, Identifiable {
    let id: String
    let text: String
    let createdAt: String?
    let authorId: String?
    let publicMetrics: PublicMetrics?
    let author: User?
    
    enum CodingKeys: String, CodingKey {
        case id
        case text
        case createdAt = "created_at"
        case authorId = "author_id"
        case publicMetrics = "public_metrics"
        case author
    }
    
    var formattedDate: String? {
        guard let createdAt = createdAt else { return nil }
        let formatter = ISO8601DateFormatter()
        guard let date = formatter.date(from: createdAt) else { return nil }
        let displayFormatter = DateFormatter()
        displayFormatter.dateStyle = .medium
        displayFormatter.timeStyle = .short
        return displayFormatter.string(from: date)
    }
}

nonisolated struct PublicMetrics: Codable {
    let retweetCount: Int?
    let likeCount: Int?
    let replyCount: Int?
    let quoteCount: Int?
    
    enum CodingKeys: String, CodingKey {
        case retweetCount = "retweet_count"
        case likeCount = "like_count"
        case replyCount = "reply_count"
        case quoteCount = "quote_count"
    }
}

nonisolated struct User: Codable, Identifiable {
    let id: String
    let name: String
    let username: String
    let profileImageUrl: String?
    
    enum CodingKeys: String, CodingKey {
        case id
        case name
        case username
        case profileImageUrl = "profile_image_url"
    }
}

nonisolated struct UserResponse: Codable {
    let data: User
}

enum APIError: Error {
    case invalidURL
    case invalidResponse
    case noData
    case httpError(statusCode: Int)
}
