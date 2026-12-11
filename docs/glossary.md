# RocketLevel glossary

Terms used in specs, code and conversations across the RocketLevel repositories. Use these
names in specs so requirements map cleanly onto code. Each entry gives the meaning first, then
where it lives in code.

> **Draft.** Definitions were inferred from code on 2026-12-11. Entries marked
> **(confirm)** are guesses about business meaning that the user has not verified yet.

## Customers, users and access

- **Client** — a customer business managed in RocketLevel; the tenant that owns dashboards,
  social profiles, AI agents and integrations. Backend `RL.DB.Entities/Client.cs`.
  `ClientCode` is a stable GUID shared with the Social Connector; `IsEnableConnector` turns
  Social v2 on for that client.
- **Owner** — the user who owns a Client (`Client.OwnerId`). **(confirm)** whether an owner
  is always the paying account holder.
- **Team member** — a person given access to one Client, with per-service roles and content
  rights (`CanManageContent`, `CanApproveContent`). Backend `ClientTeamMember`,
  `ClientTeamMemberServiceRole`.
- **User group** — a named set of users granted roles over a set of Clients. Backend
  `UserGroup`, `UserGroupClient`, `UserGroupRole`. **(confirm)** whether groups model an
  agency's staff.
- **Role / Permission** — named role with a permission list, assigned through user groups.
  Backend `Role`, `Permission`.
- **SA (Super Admin)** — RocketLevel internal administrator role (`"Super Admin"` in code).
  Only SA can use Dev Console and other internal admin screens.
- **Guest user** — a user with limited access outside the normal team model. Backend
  `GuestUser`. **(confirm)** exact use.
- **Tenant membership** — the check that the calling user may act for a Client. In the
  connector this is `RLUserClient` (`UserClients.HasAccessAsync`); never trust a client ID
  or account ownership sent by the browser.
- **Cognito** — AWS Cognito is the identity provider for users. `Client.UserId` and the
  frontend `aws-config.js` hold Cognito identities; the AI Dashboard verifies Cognito embed
  tokens.
- **Plan / meter** — subscription plans, prices, promotions and usage meters per Client.
  Backend `RL.DB.Entities/Plans`.
- **Service** — a RocketLevel product area a Client can enable (Social, AI Agent, Analytics,
  reviews and so on). Backend `ServiceClient`, `ServiceConnecting`; frontend service-state
  tests. **(confirm)** the full service list.

## Social media

- **Social v1** — the original social module, which published through **Ayrshare**. Backend
  `RL.DB.Entities/SocialNetwork` (`PlatformContent`, `PlatformProfile`, `ConnectProfile`,
  `Media`).
- **Social v2 / Social 2.0** — the replacement that publishes through RocketLevel's own Social
  Connector instead of Ayrshare. Backend `RL.DB.Entities/SocialV2` (`Sv2*` entities), service
  `RL.Social`; connector repository. Jira epics use the `RLV2-` prefix (for example RLV2-4028
  publishing, RLV2-4033 v1 data migration).
- **Ayrshare** — third-party social publishing API used by Social v1. Social v2 aims for
  option parity with it.
- **Social Connector** — the `rl-social-connector` service. It holds encrypted provider
  credentials, connects accounts through OAuth, and publishes, imports and collects analytics.
- **Provider** — a social or messaging platform adapter in the connector: Facebook,
  Instagram, Google Business Profile (`Gmb`), X, LinkedIn, TikTok, YouTube, plus Twilio and
  Zoho. Connector `SocialType` enum and `ISocialProvider` adapters.
- **GMB / GBP** — Google My Business, now Google Business Profile. Same thing; code uses
  `Gmb`.
- **Client profile** — the connector's mirror of a backend Client, holding its social slots.
  Connector `ClientProfile`.
- **Profile slot** — one place per platform on a client profile where an account can be
  connected. Connector `ProfileSocial`; one slot per `SocialType`.
- **Profile snapshot** — the backend's trusted copy of client identity and name, sent to the
  connector over RabbitMQ before an invitation can be created. Connector `ProfileSnapshot`,
  `ProfileSnapshotOutbox`; backend `RL.Social/ProfileSnapshots.md`.
- **Invitation / link session** — an expiring, revocable link that lets someone connect a
  Client's social accounts without logging in to RocketLevel. Connector `LinkSession`.
- **Connection** — an authorised OAuth grant for one provider login. Connector
  `SocialConnection`; credentials are encrypted in `ProviderAccountCredentials`.
- **Connected account** — a specific page, business location or channel selected from a
  connection (for example one Facebook Page). Connector `ConnectedAccount`.
- **OAuth session** — the browser-bound, single-use state for one OAuth round trip. Connector
  `OAuthConnectSession`.
- **Platform content / post** — one post on one platform. v1 `PlatformContent`, v2
  `Sv2PlatformContent`; the shared draft across platforms is `Sv2Content`.
- **Approval / bulk approval** — client review of posts before publishing. v1
  `BulkApprovals`, v2 `Sv2Approval`, `Sv2ContentApproval`.
- **Social command** — a versioned message from the backend asking the connector to publish
  or collect data. Connector `SocialCommand`, inbox `InboxMessage`; backend outbox
  `Sv2CommandOutbox`.
- **Worker job** — a durable unit of connector work (publish, import, analytics) claimed with
  a lease. Connector `WorkerJob`, `WorkerJobAttempt`, `WorkerSchedule`.
- **Staged publishing** — publishing in bounded steps: Validate, Prepare, Commit, Confirm,
  AfterCommit. Progress is stored encrypted in `PublicationProgress`.
- **OutcomeUnknown** — a publish whose commit may have reached the provider but was not
  confirmed. It is never retried automatically, to avoid double posting.
- **Read views** — read-only database views in the connector `connector` schema that the
  backend queries. See `rl-social-connector/docs/backend-read-contract.md`.

## AI agents

- **AI Agent (v1)** — the first voice agent product, built on **Retell**. Backend
  `RL.DB.Entities/AIAgents` (`AIAgent`, `AIAgentCall`, `AIAgentKnowledgeBase`).
- **RAA** — the second-generation agent product running on LiveKit in
  `rl-ai-agent-worker`. Backend `RL.DB.Entities/RAA2` (`RaaAgent`, `RaaAgentCall`,
  `RaaAgentAction`). **(confirm)** what RAA stands for (likely "RocketLevel AI Agent").
- **Agent worker** — the Python LiveKit process that runs RAA calls and text chats. Entry
  point `main_dynamic.py`.
- **Action** — a tool the agent's LLM can call during a call: transfer, SMS, email, end call,
  check availability, book appointment, HTTP webhook, GHL contact lookup and so on. Worker
  `framework/livekit/actions`, typed by `RaaAgentActionType`; backend `RaaAgentAction`.
- **Custom action** — a user-defined HTTP action whose parameters are filled by the AI or
  from variables (connector spec 004).
- **Variable / dynamic variable** — a named value substituted into prompts and action
  payloads with `{{var_name}}`. System variables are resolved automatically and hidden from
  the LLM. Worker `variable_resolvers.py`; backend `RaaAgentVariable`.
- **Knowledge base (KB)** — documents the agent can search during a call; several can be
  linked and queried in order. Backend `RaaAgentKnowledgeBase*`; worker spec 006.
- **Pronunciation** — administrator-defined rules for how the agent says specific words.
  Backend `RaaAgentPronunciation`; worker spec 005.
- **Template** — a reusable agent configuration to create agents from. Backend
  `RaaAgentTemplate`.
- **SIP trunk** — the telephony route connecting phone numbers to LiveKit (inbound and
  outbound). Backend `RaaSipTrunkInbound`, `RaaSipTrunkOutbound`, `AgentPhoneTrunk`.
- **Cold transfer** — hand the caller to another number and leave the call. Result
  `{"status": "cold_transferred"}`. **(confirm)** whether warm transfer is also supported.
- **Backchanneling** — short acknowledgements ("mm-hmm") while the caller speaks. Worker spec
  004.
- **Text chat mode** — an agent session with text only (no speech, audio or recording).
  Worker spec 008.
- **Task / task group** — **(confirm)** scheduled or batch agent work such as outbound call
  campaigns. Backend `RaaTask`, `RaaTaskGroup`.
- **Post-call data / sentiment** — values extracted after a call and sent on the end-call
  webhook, including `user_sentiment`. Worker spec 001.
- **for-worker API** — backend endpoints under `/aiagent` that the worker calls with
  `RL_API_URL` and `RL_API_SECRET`.

## CRM and integrations

- **GHL (GoHighLevel)** — the CRM many clients use. Agents look up and update GHL contacts and
  trigger workflows. Backend `RL.GoHighLevelSDK`, `RL.DB.Entities/RAA2/GHL*`.
- **Location (GHL)** — a sub-account inside a GHL company. Backend `GHLLocation`.
- **Returning lead / conversation memory** — recognising a known GHL contact before a call
  and loading their history. Worker spec 007.
- **Pipedream** — integration platform used to connect third-party apps such as HubSpot and
  QuickBooks. Backend `PipedreamConnection`; frontend `docs/*-pipedream-setup.md`.
- **Birdeye** — review management integration (`RL.Birdeye`, `Be*` entities).
- **CallRail** — call tracking integration (`RL.CallRail`, `Cr*` entities).
- **GA** — Google Analytics integration (`RL.GA`, `Ga*` entities).
- **Gravity Forms** — WordPress form submissions integration (`RL.GravityForm`, `Gf*`
  entities).
- **Twilio** — telephony and SMS provider; used for SIP calling and as a connector provider.
- **Zoho** — Zoho reports integration (`ZohoReports`; connector `docs/zoho-provider.md`).

## Dashboards and reporting

- **Dynamic Dashboard** — the customisable dashboard of widgets in the RL app. Backend
  `DashboardWidget`, `ClientDashboardLayout`.
- **Data source** — a reusable data configuration owned by a Client that widgets read from.
  Backend `DashboardDataSource`, `DashboardDataSourceRow`.
- **datajson** — the JSON column holding a data source row's metrics; the AI Dashboard may
  only use keys that actually appear in it.
- **v6 metrics** — the versioned metric selection on a data source
  (`MetricSelectionJson`); null means the legacy dataset pipeline.
- **Preset** — a prebuilt dashboard layout a Client can install. Backend
  `DashboardPresetInstance`.
- **Client Portal** — a data source and preset that shows client-portal snapshot metrics,
  delivered in stages (`rocket-level-backend/docs/plans/client-portal-*`). **(confirm)**
  what the client portal itself is.
- **Share link** — a public read-only link to a dashboard. Backend `DashboardShareLink`.
- **AI Dashboard / RLDashboard** — the conversational analytics assistant in
  `rl-ai-agent-dashboard-be`, embedded in the RL app.
- **Report / report card** — scheduled email reports for a Client. Backend `Report`,
  `ReportCard`.

## Engineering terms

- **Dev Console** — internal SA-only error log for API, browser and background job failures,
  with 60-day retention. Backend `RL.Auth/DevConsole.md`; frontend
  `src/utils/dev-console.ts`.
- **API gateway** — the Ocelot gateway routing `/auth`, `/social`, `/notification` and other
  prefixes to backend services. Backend `ApiGateWay/gateways.json`.
- **Outbox / inbox** — transactional messaging pattern: a sender commits a message with its
  data, and the receiver records it before processing so it runs once.
- **DLQ** — dead-letter queue for RabbitMQ messages that failed all retries.
- **staging / master / release** — `staging` is the integration branch and environment,
  `master` is production, `release/<version>` branches are cut for each release.
