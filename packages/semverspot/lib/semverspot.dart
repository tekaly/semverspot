/// SemverSpot: is this app version up to date, and where to update it.
///
/// - [SemverSpotClient]: the client of an app (ask, cache, rollout, what to
///   show), through a [SemverSpotFetcher] (the direct GET with the app key,
///   the app's own api, the engine in process).
/// - [SemverSpotServerClient]: a backend asking with its server key.
/// - [SemverSpotPublishClient]: a deploy tool publishing a release.
/// - [semverSpotEvaluate], [semverSpotLookup], [semverSpotTrackErrors],
///   [semverSpotPreview]: the rule engine the service runs.
/// - [semverSpotScenarios]: the scenarios of the demo and the tests.
library;

export 'src/client.dart'
    show
        SemverSpotCheck,
        SemverSpotClient,
        SemverSpotInfo,
        SemverSpotMemoryStore,
        SemverSpotStore,
        semverSpotClientVersion,
        semverSpotSnoozeDuration;
export 'src/constants.dart'
    show
        semverSpotAppKeyPrefix,
        semverSpotCheckPath,
        semverSpotDefaultApiUrl,
        semverSpotDefaultChannel,
        semverSpotDefaultTimeout,
        semverSpotDefaultTtl,
        semverSpotKeyParam,
        semverSpotLatestPath,
        semverSpotPlatforms,
        semverSpotPublishKeyPrefix,
        semverSpotPublishPath,
        semverSpotReleasePath,
        semverSpotServerKeyPrefix,
        semverSpotSources;
export 'src/engine.dart'
    show
        SemverSpotEvaluation,
        SemverSpotPreviewRow,
        SemverSpotRuleError,
        semverSpotEvaluate,
        semverSpotFindTrack,
        semverSpotIsReleased,
        semverSpotLookup,
        semverSpotPreview,
        semverSpotReadableTracks,
        semverSpotTrackErrors;
export 'src/enums.dart'
    show
        SemverSpotAccess,
        SemverSpotAction,
        SemverSpotCompare,
        SemverSpotMessageLevel,
        SemverSpotPrompt,
        SemverSpotReason,
        SemverSpotStatus;
export 'src/fetcher.dart'
    show
        SemverSpotException,
        SemverSpotFetcher,
        SemverSpotFunctionFetcher,
        SemverSpotHttpFetcher,
        SemverSpotSimulatedFetcher,
        semverSpotDecodeResponse;
export 'src/models.dart'
    show
        SemverSpotBlocked,
        SemverSpotErrorBody,
        SemverSpotLatest,
        SemverSpotLookup,
        SemverSpotLookupQuestion,
        SemverSpotLookupTrack,
        SemverSpotMessage,
        SemverSpotProject,
        SemverSpotPublishRequest,
        SemverSpotPublishResult,
        SemverSpotQueryModelExt,
        SemverSpotQuestion,
        SemverSpotRelease,
        SemverSpotReleaseRequest,
        SemverSpotTexts,
        SemverSpotTrack,
        SemverSpotTrackExt,
        SemverSpotVerdict,
        SemverSpotVerdictMessage,
        initSemverSpotBuilders,
        semverSpotLocalized,
        semverSpotLookupQuestionFromQuery,
        semverSpotQuestionFromQuery,
        semverSpotTrackId;
export 'src/platform.dart' show semverSpotCurrentPlatform;
export 'src/scenarios.dart'
    show
        SemverSpotScenario,
        semverSpotDemoAndroidTrack,
        semverSpotDemoProject,
        semverSpotDemoStoreUrl,
        semverSpotScenario,
        semverSpotScenarioNow,
        semverSpotScenarios;
export 'src/server_client.dart'
    show
        SemverSpotPublishClient,
        SemverSpotServerClient,
        semverSpotServerCacheDuration;
export 'src/version.dart'
    show
        semverSpotCompareOs,
        semverSpotCompareVersions,
        semverSpotIsValidRange,
        semverSpotParseVersion,
        semverSpotRangeAllows,
        semverSpotTryParseVersion,
        semverSpotVersionBuild,
        semverSpotWithoutBuild;
