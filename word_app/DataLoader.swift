import Foundation
import SwiftData

@MainActor
class DataLoader {
    /// 初期データ（initial_words.csv）を取り込んだかどうかを記録するキー
    private static let seededKey = "initialWordsSeeded_v1"

    static func loadInitialData(modelContext: ModelContext) {
        // 取り込み済みなら何もしない（ユーザーが追加・編集した単語や学習履歴を消さない）
        if UserDefaults.standard.bool(forKey: seededKey) {
            return
        }

        guard let url = Bundle.main.url(forResource: "initial_words", withExtension: "csv"),
              let content = try? String(contentsOf: url, encoding: .utf8) else {
            print("CSV file not found or could not be read.")
            return
        }

        // 既に登録済みの単語は重複して追加しない
        let existingWords = (try? modelContext.fetch(FetchDescriptor<Word>())) ?? []
        var existingEnglish = Set(existingWords.map { $0.english.lowercased() })

        let lines = content.components(separatedBy: .newlines)
        // Skip header
        for line in lines.dropFirst() {
            let columns = line.components(separatedBy: ",")
            if columns.count >= 2 {
                let english = columns[0].trimmingCharacters(in: .whitespacesAndNewlines)
                let japanese = columns[1].trimmingCharacters(in: .whitespacesAndNewlines)
                // 説明文に含まれる「,」（例: Chrome, Safari）で切れないよう、3列目以降をまとめる
                let context = columns.count > 2
                    ? columns[2...].joined(separator: ",").trimmingCharacters(in: .whitespacesAndNewlines)
                    : ""

                if !english.isEmpty && !japanese.isEmpty && !existingEnglish.contains(english.lowercased()) {
                    let word = Word(english: english, japanese: japanese, context: context)
                    modelContext.insert(word)
                    existingEnglish.insert(english.lowercased())
                }
            }
        }

        do {
            try modelContext.save()
            UserDefaults.standard.set(true, forKey: seededKey)
        } catch {
            print("Failed to save initial words: \(error)")
        }
    }
}
