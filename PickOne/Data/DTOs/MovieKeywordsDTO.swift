struct MovieKeywordsDTO: Decodable, Sendable {
    struct Keyword: Decodable, Sendable {
        let id: Int
        let name: String
    }

    let id: Int
    let keywords: [Keyword]
}
