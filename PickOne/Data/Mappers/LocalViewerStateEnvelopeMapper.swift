import Foundation

enum LocalViewerStateEnvelopeMappingError: Error, Equatable, Sendable {
    case invalidEnvelope
    case unsupportedProfileSchema
    case unsupportedCatalog
}

struct LocalViewerStateEnvelopeMapper: Sendable {
    func snapshot(from envelope: LocalViewerStateEnvelopeV4DTO) throws -> ViewerMovieStateSnapshot {
        guard envelope.envelopeSchemaVersion == LocalViewerStateEnvelopeV4DTO.schemaVersion else {
            throw LocalViewerStateEnvelopeMappingError.invalidEnvelope
        }
        guard Set(envelope.appliedConfirmationOperations).count == envelope.appliedConfirmationOperations.count else {
            throw LocalViewerStateEnvelopeMappingError.invalidEnvelope
        }
        try validateProfileState(envelope.viewerProfileState)
        let states = try envelope.viewerMovieStates.map(map)
        return try ViewerMovieStateSnapshot(
            id: ViewerStateSnapshotID(rawValue: envelope.committedStateSnapshotID),
            recommendationSuppressionEpochID: RecommendationSuppressionEpochID(
                rawValue: envelope.recommendationSuppressionEpochID
            ),
            states: states
        )
    }

    func snapshot(from envelope: LocalViewerStateEnvelopeV2DTO) throws -> ViewerMovieStateSnapshot {
        guard envelope.envelopeSchemaVersion == LocalViewerStateEnvelopeV2DTO.schemaVersion,
              envelope.viewerMovieStates.allSatisfy({ $0.pickOneProvenance == nil })
        else {
            throw LocalViewerStateEnvelopeMappingError.invalidEnvelope
        }
        try validateProfileState(envelope.viewerProfileState)
        let states = try envelope.viewerMovieStates.map(map)
        return try ViewerMovieStateSnapshot(
            id: ViewerStateSnapshotID(rawValue: envelope.committedStateSnapshotID),
            states: states
        )
    }

    func replacingStates(
        in envelope: LocalViewerStateEnvelopeV4DTO,
        snapshotID: UUID,
        states: [ViewerMovieState]
    ) -> LocalViewerStateEnvelopeV4DTO {
        LocalViewerStateEnvelopeV4DTO(
            appliedConfirmationOperations: envelope.appliedConfirmationOperations,
            envelopeSchemaVersion: LocalViewerStateEnvelopeV4DTO.schemaVersion,
            committedStateSnapshotID: snapshotID,
            recommendationSuppressionEpochID: envelope.recommendationSuppressionEpochID,
            viewerProfileState: envelope.viewerProfileState,
            viewerMovieStates: states.sorted { $0.movieID < $1.movieID }.map(map),
            migrationRecord: envelope.migrationRecord
        )
    }

    func replacingStates(
        in envelope: LocalViewerStateEnvelopeV2DTO,
        snapshotID: UUID,
        states: [ViewerMovieState]
    ) -> LocalViewerStateEnvelopeV2DTO {
        LocalViewerStateEnvelopeV2DTO(
            envelopeSchemaVersion: LocalViewerStateEnvelopeV2DTO.schemaVersion,
            committedStateSnapshotID: snapshotID,
            viewerProfileState: envelope.viewerProfileState,
            viewerMovieStates: states.sorted { $0.movieID < $1.movieID }.map(map),
            migrationRecord: envelope.migrationRecord
        )
    }

    func map(_ state: ViewerMovieState) -> ViewerMovieStateV2DTO {
        ViewerMovieStateV2DTO(
            movieID: state.movieID,
            title: state.displayMetadata.title,
            releaseYear: state.displayMetadata.releaseYear,
            posterPath: state.displayMetadata.posterPath,
            watchState: state.watchState == .watched ? "watched" : "unwatched",
            preference: state.preference.map(map),
            watchlistAddedAt: state.watchlistIntent?.addedAt,
            stateChangedAt: state.stateChangedAt,
            pickOneProvenance: state.pickOneProvenance.map {
                PickOneViewingProvenanceDTO(
                    source: "homePick",
                    confirmationOperationID: $0.confirmationOperationID,
                    confirmedAt: $0.confirmedAt
                )
            }
        )
    }

    private func map(_ dto: ViewerMovieStateV2DTO) throws -> ViewerMovieState {
        let watchState: MovieWatchState = switch dto.watchState {
            case "watched": .watched
            case "unwatched": .unwatched
            default: throw LocalViewerStateEnvelopeMappingError.invalidEnvelope
        }
        return try ViewerMovieState(
            movieID: dto.movieID,
            displayMetadata: MovieFeedbackMetadata(
                title: dto.title,
                releaseYear: dto.releaseYear,
                posterPath: dto.posterPath
            ),
            watchState: watchState,
            preference: dto.preference.map(map),
            watchlistIntent: dto.watchlistAddedAt.map(WatchlistIntent.init),
            stateChangedAt: dto.stateChangedAt,
            pickOneProvenance: dto.pickOneProvenance.map {
                guard $0.source == "homePick" else { throw LocalViewerStateEnvelopeMappingError.invalidEnvelope }
                return PickOneViewingProvenance(
                    confirmationOperationID: $0.confirmationOperationID,
                    confirmedAt: $0.confirmedAt
                )
            }
        )
    }

    private func map(_ preference: MoviePreference) -> ViewerMoviePreferenceV2DTO {
        switch preference {
            case let .reaction(reaction):
                ViewerMoviePreferenceV2DTO(
                    kind: "reaction",
                    reaction: reaction.rawValue
                )
            case .notInterested:
                ViewerMoviePreferenceV2DTO(kind: "notInterested", reaction: nil)
        }
    }

    private func map(_ dto: ViewerMoviePreferenceV2DTO) throws -> MoviePreference {
        switch (dto.kind, dto.reaction) {
            case let ("reaction", rawReaction?):
                guard let reaction = MovieReaction(rawValue: rawReaction) else {
                    throw LocalViewerStateEnvelopeMappingError.invalidEnvelope
                }
                return .reaction(reaction)
            case ("notInterested", nil):
                return .notInterested
            default:
                throw LocalViewerStateEnvelopeMappingError.invalidEnvelope
        }
    }

    private func validateProfileState(_ state: LocalViewerProfileStateV2DTO) throws {
        switch (state.completedProfile, state.profileDraft?.kind) {
            case (nil, nil), (nil, .firstOnboarding), (_?, nil), (_?, .recalibration):
                break
            case (nil, .recalibration), (_?, .firstOnboarding):
                throw LocalViewerStateEnvelopeMappingError.invalidEnvelope
        }

        if let profile = state.completedProfile {
            try validate(profile)
        }
        if let draft = state.profileDraft {
            try validate(draft)
        }
    }

    private func validate(_ profile: CompletedViewerProfileV2DTO) throws {
        guard profile.profileSchemaVersion == CompletedViewerProfileV2DTO.schemaVersion else {
            throw LocalViewerStateEnvelopeMappingError.unsupportedProfileSchema
        }
        guard ViewingRegion(code: profile.regionCode).isSupported,
              !profile.selectedProviderIDs.isEmpty
        else {
            throw LocalViewerStateEnvelopeMappingError.invalidEnvelope
        }
        try validate(profile.lastCompletedCatalogReference)
        _ = try services(from: profile.selectedProviderIDs, details: profile.selectedServices)
    }

    private func validate(_ draft: ViewerProfileDraftV2DTO) throws {
        let catalog = try map(draft.frozenCatalog)
        let reactions = try draft.reactionsByMovieID.mapValues { rawValue in
            guard let reaction = CalibrationReaction(rawValue: rawValue) else {
                throw LocalViewerStateEnvelopeMappingError.invalidEnvelope
            }
            return reaction
        }

        do {
            switch draft.kind {
                case .firstOnboarding:
                    guard let rawStep = draft.currentStep,
                          let step = FirstOnboardingStep(rawValue: rawStep),
                          let selectedProviderIDs = draft.selectedProviderIDs
                    else {
                        throw LocalViewerStateEnvelopeMappingError.invalidEnvelope
                    }
                    try ViewerProfileValidator.validate(
                        draft: FirstOnboardingDraft(
                            catalogID: catalog.id,
                            step: step,
                            selectedServices: services(from: selectedProviderIDs, details: draft.selectedServices),
                            reactions: reactions,
                            currentCatalogPosition: draft.currentCatalogPosition,
                            optionalExtensionAccepted: draft.optionalExtensionAccepted,
                            isCatalogFrozen: draft.catalogIsFrozen ?? (step != .services)
                        ),
                        catalog: catalog
                    )
                case .recalibration:
                    guard draft.currentStep == nil, draft.selectedProviderIDs == nil else {
                        throw LocalViewerStateEnvelopeMappingError.invalidEnvelope
                    }
                    try ViewerProfileValidator.validate(
                        draft: RecalibrationDraft(
                            catalogID: catalog.id,
                            reactions: reactions,
                            currentCatalogPosition: draft.currentCatalogPosition,
                            optionalExtensionAccepted: draft.optionalExtensionAccepted
                        ),
                        catalog: catalog
                    )
            }
        } catch is ViewerProfileValidationError {
            throw LocalViewerStateEnvelopeMappingError.invalidEnvelope
        }
    }

    private func map(_ dto: FrozenCalibrationCatalogV2DTO) throws -> CalibrationCatalog {
        try validate(dto.reference)
        let orders = dto.movies.map(\.order)
        guard Set(orders).count == orders.count,
              orders.sorted() == Array(0 ..< dto.movies.count)
        else {
            throw LocalViewerStateEnvelopeMappingError.invalidEnvelope
        }
        let movies = try dto.movies.sorted { $0.order < $1.order }.map { movie in
            guard let block = CalibrationCatalogBlock(rawValue: movie.block) else {
                throw LocalViewerStateEnvelopeMappingError.invalidEnvelope
            }
            return CalibrationMovie(
                id: movie.movieID,
                titleKnownInSpain: movie.titleKnownInSpain,
                originalOrEnglishTitle: movie.originalOrEnglishTitle,
                year: movie.year,
                originalLanguage: movie.originalLanguage,
                block: block
            )
        }
        let snapshot = CalibrationCatalogSnapshot(
            reference: CalibrationCatalogReference(
                schemaVersion: dto.reference.schemaVersion,
                catalogID: dto.reference.catalogID,
                version: dto.reference.version,
                region: dto.reference.regionCode,
                locale: dto.reference.localeIdentifier
            ),
            movies: movies,
            updatedAt: dto.updatedAt
        )
        do {
            try CalibrationCatalogValidator.validate(
                snapshot,
                expectedRegion: ViewingRegion.spain.code,
                expectedLocale: "es-ES"
            )
        } catch CalibrationCatalogValidationError.unsupportedSchema {
            throw LocalViewerStateEnvelopeMappingError.unsupportedCatalog
        } catch is CalibrationCatalogValidationError {
            throw LocalViewerStateEnvelopeMappingError.invalidEnvelope
        }
        return snapshot.catalog
    }

    private func validate(_ reference: CalibrationCatalogReferenceV2DTO) throws {
        guard reference.schemaVersion == 1 else {
            throw LocalViewerStateEnvelopeMappingError.unsupportedCatalog
        }
        guard !reference.catalogID.isEmpty,
              reference.version > 0,
              reference.regionCode.uppercased() == ViewingRegion.spain.code,
              reference.localeIdentifier == "es-ES"
        else {
            throw LocalViewerStateEnvelopeMappingError.invalidEnvelope
        }
    }

    private func services(
        from ids: [Int],
        details: [SelectedStreamingServiceDTO]? = nil
    ) throws -> [StreamingService] {
        do {
            return try SelectedStreamingServices.resolve(providerIDs: ids, details: details)
        } catch {
            throw LocalViewerStateEnvelopeMappingError.invalidEnvelope
        }
    }
}
