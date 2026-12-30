/// Transforms every element with at most `limit` operations in flight,
/// preserving the input order.
func boundedConcurrentMap<Element: Sendable, Output: Sendable>(
    _ elements: [Element],
    limit: Int,
    operation: @escaping @Sendable (Element) async throws -> Output
) async throws -> [Output] {
    var results = [Output?](repeating: nil, count: elements.count)
    var nextIndex = 0

    try await withThrowingTaskGroup(of: (Int, Output).self) { group in
        func addTask(at index: Int) {
            let element = elements[index]
            group.addTask {
                try await (index, operation(element))
            }
        }

        while nextIndex < min(limit, elements.count) {
            addTask(at: nextIndex)
            nextIndex += 1
        }

        while let (index, output) = try await group.next() {
            results[index] = output
            try Task.checkCancellation()
            if nextIndex < elements.count {
                addTask(at: nextIndex)
                nextIndex += 1
            }
        }
    }
    return results.compactMap(\.self)
}
