//
//  TimelineView.swift
//  demo-ios-app
//
//  Timeline view displaying user's tweets
//

import SwiftUI
#if os(iOS) || os(visionOS)
import UIKit
#elseif os(macOS)
import AppKit
#endif

struct TimelineView: View {
    @ObservedObject var authManager = AuthManager.shared
    @State private var tweets: [Tweet] = []
    @State private var isLoading = false
    @State private var errorMessage: String?
    
    var body: some View {
        NavigationView {
            ZStack {
                Color.black.ignoresSafeArea()
                
                if isLoading && tweets.isEmpty {
                    ProgressView("Loading timeline...")
                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                        .foregroundColor(.white)
                } else if let errorMessage = errorMessage {
                    VStack(spacing: 20) {
                        Image(systemName: "exclamationmark.triangle")
                            .font(.system(size: 50))
                            .foregroundColor(.orange)
                        Text(errorMessage)
                            .multilineTextAlignment(.center)
                            .foregroundColor(.white)
                            .padding()
                        Button("Retry") {
                            loadTimeline()
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.white)
                    }
                    .padding()
                } else if tweets.isEmpty {
                    VStack(spacing: 20) {
                        Text("No tweets found")
                            .font(.headline)
                            .foregroundColor(.gray)
                    }
                } else {
                    List {
                        if let user = authManager.currentUser {
                            UserHeaderView(user: user)
                                .listRowInsets(EdgeInsets())
                        }
                        
                        ForEach(tweets) { tweet in
                            TweetRowView(tweet: tweet)
                                .listRowInsets(EdgeInsets(top: 12, leading: 16, bottom: 12, trailing: 16))
                        }
                    }
                    .listStyle(.plain)
                    .scrollContentBackground(.hidden)
                    .background(Color.black)
                    .refreshable {
                        await loadTimelineAsync()
                    }
                }
            }
            .navigationTitle("Timeline")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(Color.black, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
            #if os(iOS) || os(visionOS)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: {
                        authManager.logout()
                    }) {
                        Text("Logout")
                            .foregroundColor(.red)
                    }
                }
            }
            #else
            .toolbar {
                ToolbarItem(placement: .automatic) {
                    Button(action: {
                        authManager.logout()
                    }) {
                        Text("Logout")
                            .foregroundColor(.red)
                    }
                }
            }
            #endif
            .onAppear {
                loadTimeline()
            }
        }
        .preferredColorScheme(.dark)
    }
    
    private func loadTimeline() {
        Task {
            await loadTimelineAsync()
        }
    }
    
    private func loadTimelineAsync() async {
        guard let token = authManager.accessToken else {
            errorMessage = "No access token available"
            return
        }
        
        isLoading = true
        errorMessage = nil
        
        // Refresh token if needed
        let validToken = await authManager.refreshAccessTokenIfNeeded() ?? token
        
        await MainActor.run {
            isLoading = true
        }
        
        XAPIClient.shared.getUserTimeline(accessToken: validToken, maxResults: 20) { result in
            Task { @MainActor in
                self.isLoading = false
                
                switch result {
                case .success(let timeline):
                    if let timelineTweets = timeline.data {
                        // Map users to tweets
                        let userDict: [String: User] = {
                            if let users = timeline.includes?.users {
                                return Dictionary(uniqueKeysWithValues: users.map { ($0.id, $0) })
                            }
                            return [:]
                        }()
                        
                        let tweetsWithAuthors = timelineTweets.map { tweet -> Tweet in
                            if let authorId = tweet.authorId,
                               let author = userDict[authorId] {
                                return Tweet(
                                    id: tweet.id,
                                    text: tweet.text,
                                    createdAt: tweet.createdAt,
                                    authorId: tweet.authorId,
                                    publicMetrics: tweet.publicMetrics,
                                    author: author
                                )
                            }
                            return tweet
                        }
                        
                        self.tweets = tweetsWithAuthors
                        self.errorMessage = nil
                    } else {
                        self.tweets = []
                    }
                    
                case .failure(let error):
                    self.errorMessage = "Failed to load timeline: \(error.localizedDescription)"
                    print("Timeline error: \(error)")
                }
            }
        }
    }
}

// MARK: - User Header View

struct UserHeaderView: View {
    let user: User
    
    var body: some View {
        HStack(spacing: 12) {
            if let imageUrl = user.profileImageUrl, let url = URL(string: imageUrl) {
                AsyncImage(url: url) { image in
                    image
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                } placeholder: {
                    Circle()
                        .fill(Color.gray.opacity(0.3))
                }
                .frame(width: 50, height: 50)
                .clipShape(Circle())
            } else {
                Circle()
                    .fill(Color.gray.opacity(0.3))
                    .frame(width: 50, height: 50)
                    .overlay(
                        Text(user.name.prefix(1).uppercased())
                            .font(.title2)
                            .fontWeight(.bold)
                            .foregroundColor(.white)
                    )
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text(user.name)
                    .font(.headline)
                    .foregroundColor(.white)
                Text("@\(user.username)")
                    .font(.subheadline)
                    .foregroundColor(.gray)
            }
            
            Spacer()
        }
        .padding()
        .background(Color.black)
        .listRowBackground(Color.black)
    }
}

// MARK: - Tweet Row View

struct TweetRowView: View {
    let tweet: Tweet
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let author = tweet.author {
                HStack(spacing: 8) {
                    if let imageUrl = author.profileImageUrl, let url = URL(string: imageUrl) {
                        AsyncImage(url: url) { image in
                            image
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                        } placeholder: {
                            Circle()
                                .fill(Color.gray.opacity(0.3))
                        }
                        .frame(width: 32, height: 32)
                        .clipShape(Circle())
                    }
                    
                    VStack(alignment: .leading, spacing: 2) {
                        Text(author.name)
                            .font(.subheadline)
                            .fontWeight(.semibold)
                            .foregroundColor(.white)
                        Text("@\(author.username)")
                            .font(.caption)
                            .foregroundColor(.gray)
                    }
                    
                    Spacer()
                    
                    if let date = tweet.formattedDate {
                        Text(date)
                            .font(.caption)
                            .foregroundColor(.gray)
                    }
                }
            }
            
            Text(tweet.text)
                .font(.body)
                .foregroundColor(.white)
                .fixedSize(horizontal: false, vertical: true)
            
            if let metrics = tweet.publicMetrics {
                HStack(spacing: 16) {
                    if let likes = metrics.likeCount {
                        Label("\(likes)", systemImage: "heart")
                            .font(.caption)
                            .foregroundColor(.gray)
                    }
                    if let retweets = metrics.retweetCount {
                        Label("\(retweets)", systemImage: "arrow.2.squarepath")
                            .font(.caption)
                            .foregroundColor(.gray)
                    }
                    if let replies = metrics.replyCount {
                        Label("\(replies)", systemImage: "bubble.left")
                            .font(.caption)
                            .foregroundColor(.gray)
                    }
                }
            }
        }
        .padding(.vertical, 4)
        .listRowBackground(Color.black)
    }
}

#Preview {
    TimelineView()
}
