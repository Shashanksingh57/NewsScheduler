import Foundation
import UIKit

class DeepLinkBuilder {
    static let shared = DeepLinkBuilder()
    
    private init() {}
    
    func buildURL(for topics: [Topic]) -> URL? {
        guard !topics.isEmpty else { return nil }
        
        if topics.count == 1 {
            return URL(string: topics.first!.urlScheme)
        }
        
        let searchTerms = topics.map { $0.name }.joined(separator: " ")
        let encodedQuery = searchTerms.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? searchTerms
        let urlString = "applenews://search?q=\(encodedQuery)"
        
        return URL(string: urlString)
    }
    
    func canOpenAppleNews() -> Bool {
        guard let url = URL(string: "applenews://") else { return false }
        return UIApplication.shared.canOpenURL(url)
    }
    
    func openAppleNews(with topics: [Topic]) {
        guard let url = buildURL(for: topics) else {
            openAppleNewsMain()
            return
        }
        
        if UIApplication.shared.canOpenURL(url) {
            UIApplication.shared.open(url) { [weak self] success in
                if !success {
                    self?.openAppleNewsMain()
                }
            }
        } else {
            openAppleNewsMain()
        }
    }
    
    private func openAppleNewsMain() {
        if let fallbackURL = URL(string: "applenews://"),
           UIApplication.shared.canOpenURL(fallbackURL) {
            UIApplication.shared.open(fallbackURL)
        } else {
            openAppStore()
        }
    }
    
    private func openAppStore() {
        guard let appStoreURL = URL(string: "https://apps.apple.com/app/apple-news/id1066498020") else { return }
        UIApplication.shared.open(appStoreURL)
    }
    
    func validateURL(_ urlString: String) -> Bool {
        guard let url = URL(string: urlString) else { return false }
        return url.scheme == "applenews"
    }
}