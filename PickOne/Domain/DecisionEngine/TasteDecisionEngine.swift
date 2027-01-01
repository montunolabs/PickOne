struct TasteDecisionEngine: DecisionSelecting, Sendable {
    func select(from input: DecisionEngineInput) -> DecisionSelection {
        select(from: rankedCandidates(from: input))
    }

    func rankedCandidates(
        from input: DecisionEngineInput,
        allowingShownMovieIDs: Set<Int> = []
    ) -> [RankedDecisionCandidate] {
        let ratedMovieIDs = Set(
            input.profile.evidence
                .filter(\.reaction.meansWatchedInCalibration)
                .map(\.movieID)
        )
        let excludedMovieIDs = input.recommendationExcludedMovieIDs.union(ratedMovieIDs)
        let model = TasteModel(profile: input.profile)
        let scoring = TasteScoring(
            model: model, requestedGenreIDs: Set(input.mood?.requestedGenreIDs ?? [])
        )
        let reasoning = TasteReasoning(model: model)

        return input.candidates.compactMap { candidate in
            let isSaved = input.savedUnwatchedMovieIDs.contains(candidate.movieID)
            guard
                candidate.availability == .eligible,
                !excludedMovieIDs.contains(candidate.movieID),
                allowingShownMovieIDs.contains(candidate.movieID)
                || !input.currentCycleShownMovieIDs.contains(candidate.movieID),
                let score = scoring.score(candidate, isSaved: isSaved),
                let evidence = reasoning.primaryEvidence(
                    for: candidate,
                    score: score,
                    isSaved: isSaved,
                    mood: input.mood
                )
            else {
                return nil
            }
            return RankedDecisionCandidate(
                candidate: candidate,
                score: score,
                primaryEvidence: evidence
            )
        }
    }

    /// Each role looks for something different: the safest match, a good match
    /// that is unlike the first, and a well-rated movie few people know.
    /// Selecting again from only the winners keeps their roles.
    func select(from rankedCandidates: [RankedDecisionCandidate]) -> DecisionSelection {
        var remaining = rankedCandidates
        var selected: [RankedDecisionCandidate] = []
        var recommendations: [DecisionRecommendation] = []

        for role in [DecisionRole.safeChoice, .stretchChoice, .discoveryChoice] {
            guard let winner = best(for: role, in: remaining, selected: selected) else {
                break
            }
            remaining.removeAll { $0.candidate.movieID == winner.candidate.movieID }
            recommendations.append(DecisionRecommendation(
                candidate: winner.candidate,
                role: role,
                evidence: RecommendationEvidence(
                    primary: winner.primaryEvidence,
                    diversity: diversityEvidence(for: winner, selected: selected)
                )
            ))
            selected.append(winner)
        }
        return DecisionSelection(recommendations: recommendations)
    }

    func isPreferred(
        _ first: RankedDecisionCandidate,
        over second: RankedDecisionCandidate,
        selected: [RankedDecisionCandidate]
    ) -> Bool {
        isPreferred(first, over: second) {
            $0.score.rank - 25 * overlap(of: $0, with: selected)
        }
    }

    private func best(
        for role: DecisionRole,
        in candidates: [RankedDecisionCandidate],
        selected: [RankedDecisionCandidate]
    ) -> RankedDecisionCandidate? {
        let pool = pools(for: role, selected: selected).lazy
            .map { candidates.filter($0) }
            .first { !$0.isEmpty } ?? candidates
        return pool.min {
            isPreferred($0, over: $1) { value(of: $0, for: role, selected: selected) }
        }
    }

    /// What each role accepts, from strict to loose. Without a match, the role
    /// takes the best remaining candidate.
    private func pools(
        for role: DecisionRole,
        selected: [RankedDecisionCandidate]
    ) -> [(RankedDecisionCandidate) -> Bool] {
        switch role {
            case .safeChoice:
                [
                    { $0.score.isSafe },
                    { $0.score.unprovenGenreCount == 0 },
                ]
            case .stretchChoice:
                [
                    { $0.score.unprovenGenreCount <= 1 && overlap(of: $0, with: selected) <= 0.35 },
                ]
            case .discoveryChoice:
                [
                    {
                        voteCount(of: $0) < 1200
                            && TasteScoring.trustedRating(of: $0.candidate) >= 6.5
                            && $0.score.unprovenGenreCount == 0
                            && $0.score.similarity >= 0.2
                            && overlap(of: $0, with: selected) <= 0.5
                    },
                    { voteCount(of: $0) < 2500 && overlap(of: $0, with: selected) <= 0.6 },
                ]
        }
    }

    private func value(
        of candidate: RankedDecisionCandidate,
        for role: DecisionRole,
        selected: [RankedDecisionCandidate]
    ) -> Double {
        let score = candidate.score
        return switch role {
            case .safeChoice:
                score.rank
            case .stretchChoice:
                score.rank - 25 * overlap(of: candidate, with: selected)
            case .discoveryChoice:
                score.rank + 10 * score.quality + 14 * score.focus
                    - 15 * overlap(of: candidate, with: selected)
        }
    }

    private func isPreferred(
        _ first: RankedDecisionCandidate,
        over second: RankedDecisionCandidate,
        by value: (RankedDecisionCandidate) -> Double
    ) -> Bool {
        let firstValue = value(first)
        let secondValue = value(second)
        if firstValue != secondValue {
            return firstValue > secondValue
        }
        if first.score.quality != second.score.quality {
            return first.score.quality > second.score.quality
        }
        return first.candidate.movieID < second.candidate.movieID
    }

    private func overlap(
        of candidate: RankedDecisionCandidate,
        with selected: [RankedDecisionCandidate]
    ) -> Double {
        selected
            .map { MovieSimilarity.overlap(candidate.candidate, $0.candidate) }
            .max() ?? 0
    }

    private func voteCount(of candidate: RankedDecisionCandidate) -> Int {
        candidate.candidate.voteCount ?? 0
    }

    private func diversityEvidence(
        for candidate: RankedDecisionCandidate,
        selected: [RankedDecisionCandidate]
    ) -> RecommendationDiversityEvidence? {
        let otherGenres = selected.map(\.candidate.genres).filter { !$0.isEmpty }
        guard
            !candidate.candidate.genres.isEmpty,
            !otherGenres.isEmpty,
            !otherGenres.contains(candidate.candidate.genres)
        else {
            return nil
        }
        return .diverseDirection
    }
}

struct RankedDecisionCandidate {
    let candidate: DecisionCandidate
    let score: TasteScore
    let primaryEvidence: RecommendationPrimaryEvidence
}
