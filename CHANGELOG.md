# Changelog

What changed for operators in each Coral release, newest first. Each section is
the release notes of the Coral release of the same version, added here when its
`coralctl` is published.

## [0.10.4] - 2026-12-10

A cluster people sign in to keeps refusing what IAM refuses even while its authorizer is not answering.

### What's new

- **The authorizer is part of a structured authorizer chain.** On a cluster people sign in to through the authorization server, the apiserver reads `--authorization-config`: Node, the IAM authorizer, then RBAC.
  - Only people the authorization server signed in are sent to the authorizer. ServiceAccounts, `system:` users and the platform's own controllers go straight to Node and RBAC, without the authorizer being asked.
  - When the authorizer does not answer within 2 seconds, that person's request is refused, whatever RBAC grants them, with an error naming the authorizer (HTTP 500). A `Deny` is never skipped and ServiceAccounts are not affected. Before, RBAC decided alone while the authorizer was down, so a `Deny` was not enforced.
  - The control plane of such a cluster runs `ghcr.io/osie/k0s`, upstream k0s with one change: it leaves out its `--authorization-mode` default when an authorization configuration is given, which kube-apiserver requires. The Kubernetes, etcd, containerd and konnectivity binaries it embeds are upstream's. The change is proposed to k0s, and the carried build goes away once a k0s release includes it.
  - A cluster that does not use the authorization server keeps upstream's k0s image.

### Fixes

- **Sveltos no longer applies a MariaDB service's backup objects again after each scheduled backup.** The hub, and every platform cluster that hosts tenant control planes, run Sveltos 1.18.0, which honours a drift exclusion on an annotation. The position each backup reached, which the MariaDB operator writes on the backup object, is left out of drift detection.
- **An upgrade applies a service's profile again only when the catalogue content it reads changes.** Since 0.10.3 each release names itself on the catalogue it publishes, and Sveltos counted that as a change to every profile that reads the catalogue, so every service read `Updating` until its profile was applied again, on every upgrade. Profiles now read only the catalogue's content.

### Upgrading

- `coralctl hub upgrade` from 0.10.1, 0.10.2 or 0.10.3, with the release's chart.
- What changes on a running region:
  - each tenant cluster people sign in to through the authorization server restarts its control plane once, onto `ghcr.io/osie/k0s` and the authorizer chain;
  - the hub's Sveltos moves from 1.17.0 to 1.18.0. Its nine controller Deployments roll once, and so do the drift-detection-manager and sveltos-agent it runs for each cluster. No Sveltos CRD changes, and one Role in `projectsveltos` also grants `configmaps`;
  - each platform cluster that hosts tenant control planes moves its own Sveltos to 1.18.0 the same way. Nothing is installed in tenant clusters;
  - every service's profile is applied once more, with the same content, because what Sveltos compares to decide a change moves from the whole catalogue to its content. Services read `Updating` until their profile lands, a few minutes on a platform cluster that is also rolling Sveltos (2 to 4 minutes measured with 15 services on one), and nothing restarts. The profiles that install the platform's add-ons and the engines' operators are applied once more the same way. From this release on, an upgrade applies a service's profile again only when the catalogue content it reads changes;
  - each MariaDB service with scheduled backups also has its backups profile applied once more, carrying the exclusion. A profile Sveltos only applies again with the content it last delivered, such as while its drift managers restart onto 1.18.0, keeps the service `Ready`;
  - from 0.10.1 or 0.10.2, the changes 0.10.3 lists. One more: the carried cloud controller may rewrite an existing health monitor on a pool load balancer once, a rename, which reloads that load balancer. `coral.osie.io/hold-listener-changes` does not hold the cloud controller's own writes;
  - from 0.10.1 or 0.10.2, an access policy stored before 0.10.3 that names `urn:servicehub:` stops reaching its clusters (`AccessPolicyDelivered` False, `AccessGrantRefused`) until it is pushed again naming `urn:kubernetes:`.
- `ghcr.io/osie/k0s` must be pullable by the platform clusters, as every other image the hub runs; a registry mirror needs it beside upstream's k0s, and Sveltos 1.18.0's images (`docker.io/projectsveltos/*:v1.18.0`, with the drift-detection-manager and sveltos-agent pinned by digest) before the upgrade.
- No service's pods restart.

## [0.10.3] - 2026-12-08

The nodes every public endpoint enters through now spread across hypervisors, a failed node leaves the load balancer within about 15 seconds, and RabbitMQ 4.4 can be ordered.

### What's new

- **RabbitMQ 4.4 is offered until 2027-07-31, the end of the vendor's community support.**
  - A new RabbitMQ service may name 4.4, which runs 4.4.1. An App that names no default version now offers 4.4 by default, and an App that lists its allowed versions offers 4.4 once it is added to that list.
  - RabbitMQ 4.3 is still offered until 2027-01-31, and the catalogue shows its end of life.
  - A 4.3 service upgrades to 4.4 in place. The brokers are replaced one at a time on their own volumes, and the move is one-way. It is checked as 4.2 to 4.3 is: every broker ready and every stable feature flag enabled first.
  - A service moves along RabbitMQ's own rolling upgrade paths. A 4.2 service upgrades to 4.3 or straight to 4.4, in place and checked the same way. A step RabbitMQ does not list, such as 4.1 to 4.3, is refused as before.
  - Running RabbitMQ services are not changed. The RabbitMQ cluster operator stays at 2.23.0 and the 4.2 and 4.3 images are unchanged, so no broker restarts.
- **Health monitors on every public endpoint's listeners.**
  - Every listener on a platform cluster's pool load balancers now carries a TCP health monitor (delay 5 s, timeout 3 s, two retries). A node that stops answering leaves every pool within about 15 seconds, instead of taking a share of new connections until node repair replaces it. Measured on a lab: when a member node was stopped hard, with no drain, 4 new connections failed in the 17 seconds before the monitors took it out. It rejoined every pool 2 minutes after it was started, with no connection failing.
  - The platform clusters run a carried build of the OpenStack cloud controller (`ghcr.io/osie/openstack-cloud-controller-manager`, one per Kubernetes minor). It fixes how the upstream controller names a monitor on a shared load balancer: upstream renamed every monitor on each node change and each leader change, and every rename reconfigured the load balancer.
  - `coral.osie.io/hold-listener-changes` on the PlatformCluster, which since 0.10.2 holds new public endpoints, now also holds the monitor roll and every member move where they are, and the condition names the hold. A connection limit still reaches only the listeners and load balancers built after it is declared, as in 0.10.2.
  - A running region gets the monitors one listener at a time, at most one every 10 minutes per load balancer, and only once the carried cloud controller runs on every node of the platform cluster. The pool load balancers' `healthMonitorsThrough` and the `PoolLoadBalancersHealthy` condition show how far the roll has come.
  - A load balancer whose listener has no ready pod behind it, a service still starting or a suspended one, reads operating status DEGRADED or ERROR. That is not a fault, and nothing alerts on it.
- **The load balancer members spread across hypervisors.**
  - Every public endpoint of a platform cluster enters through three of its nodes, the load balancer members. They are now chosen on separate hypervisors, then separate zones.
  - Members that share a hypervisor are moved, one step at a time and without replacing any machine. Coral adds a member on another hypervisor, then releases one from the crowded host. Each step waits until every pool lists the members and the pool load balancers have taken no change for 15 minutes. Three members on one host take four steps, about an hour. There are never fewer than three members.
  - The `BalancerMembersSpread` condition says where the members are and what the next step waits on. `CoralBalancerMembersOnOneHypervisor` fires when they still share a host after two hours: Coral is waiting on something it names, or no Ready node on another hypervisor can serve.
  - Every pool Service now names its members in `coral.osie.io/balancer-members`, because the cloud controller re-reads a load balancer's nodes only when its Service changes, never on a node label. This is the first release that registers a new member in the pools at once.

- **A cluster's control plane decides IAM verb statements itself, and enforces Deny.** On a cluster people sign in to through the authorization server, the apiserver asks a small authorizer beside it before RBAC. A statement's `kubernetes:<Verb>` actions are decided there, so a revoked grant stops working within about a minute without a binding to remove; a `Deny` refuses what it names whatever RBAC holds, the tenant's own RoleBindings included, and `PUT /v1/projects/{project}/access` now takes `Effect: Deny`. Only `kubernetes:Bind` still renders RBAC. A refused person reads why at the end of kubectl's Forbidden: `policy "<name>" denies this on cluster "<name>"`, `no policy grants you access to cluster "<name>"; ask an organization admin`, or `none of your policies on cluster "<name>" allows this`. A running control plane keeps the authorizer build it started with until its Kubernetes version or the authorizer protocol changes, so a later Coral upgrade restarts no apiserver unless the authorizer itself changes.
- **A service whose engine operator stops working says so.** An engine operator can stop reconciling while its pod stays Ready and logs nothing. Before, a new service waiting on it read only "no member is answering yet". Now, when the service's own engine resource has carried no status for 10 minutes after it was created, the service reads `OperatorNotReconciling` and names the resource, and `CoralEngineOperatorNotReconciling` fires. Coral restarts nothing; the alert gives the command that takes a goroutine dump, which also restarts the operator.

### Fixes

- **A hub upgrade no longer reads serving services as Degraded.** The new manager read the catalogue the previous release had projected before its own projection replaced it, and for about 15 seconds services read Degraded/BlueprintInvalid. Each projection now names the release that wrote it. For 10 minutes after it starts, a manager treats another release's projection as "not projected yet", and the API answers 503 with Retry-After during that moment. On the first upgrade to 0.10.3 every service's profile is applied once more, and a service reads Updating for a few seconds; nothing restarts.
- The API contract names `ServiceNode.ready` once, so a strict YAML parser reads it. The PlatformCluster `ROLE` printer column is gone; it read a field no release serves.
- A version is offered through its end-of-life date, which is its last supported day, and refused from the day after. Before, it was refused from the date itself, a day early. End of maintenance moves the same way.
- A Valkey service created with one member and no `shards` is a single node, the catalogue's default shape. Before, it was refused, because the shard count defaulted to 3. A create that names its shards, or more members, is unchanged.
- The Valkey catalogue says a single node runs in cluster mode, as it always has: a command touching keys in different hash slots is refused with CROSSSLOT, and there is only database 0. It said a single node had neither rule.
- `coralctl hub rebuild` says what it replaces, `hub catalog`'s help ends its sentence, and `hub create` and `hub backup` say "secrets key".
- The load balancer replacement in `coralctl` tells the operator to run `hub create`. It named `hub apply`, which does not exist.
- Alert texts name the status fields this release serves.
- The contract says which names an endpoint carries: `client` for an engine with one protocol, each protocol's own name for an engine with two (such as `amqp` and `management`), and `api` for a cluster's API server. The catalogue's `platform.version` is described as what it is, the baseline the platform runs on (such as `v1`), not the release.

### Response changes

- Two services exchanging published endpoints is called a swap. `POST /v1/services/{id}/swap-endpoints` with `{"with": "<the other service's id>"}` replaces `/takeover` and its `source`; the operation verb is `swapEndpoints`. A service's status carries `canSwapEndpoints` and `swapEndpointsBlockedMessage`, and the record of a swap is `endpointSwap` with `with`, `withName`, `at` and `requested`, true on the service the swap was asked on. `/takeover` answers as a removed route naming the new one.

- IAM resources on a cluster are named `urn:kubernetes:<scope>:<org>:cluster/<id>[/namespace/<ns>][/<rest>]`. A `PUT /v1/projects/{project}/access` that names `urn:servicehub:` is refused with the name it expects. The actions are unchanged, `kubernetes:Bind` and `kubernetes:<Verb>`, and so is the shape after the service segment.

- The private-endpoint reasons' sentences say "service" instead of "database", and `PrivateEndpointAwaitingMember` also names the network interface it waits for. The reason codes are unchanged.
- A new Valkey service created with one member and no `shards` stores `parameters.shards: "1"`.

### Upgrading

- `coralctl hub upgrade` from 0.10.1 or 0.10.2, with the release's chart.
- What changes on a running region, in order:
  - each platform cluster's cloud controller is replaced by the carried build, one node at a time;
  - every pool Service gains `coral.osie.io/balancer-members`. The cloud controller reads each one and writes nothing while the members are unchanged;
  - the health monitors arrive one listener at a time, at most one every 10 minutes per load balancer;
  - members that share a hypervisor move, one step every 15 minutes or more;
  - services read Updating for a few seconds while their profiles are applied once more;
  - each tenant cluster people sign in to through the authorization server restarts its control plane once, to start the authorizer beside its apiserver;
  - a service whose endpoints were taken over before this release keeps answering where it does, and its record of that takeover is dropped: `spec.endpointTakeover` is gone, and `endpointSwap` is written only by a swap from this release on.
  - each monitor write reloads its load balancer; on a pool at Octavia's default limit under connections that never end, each reload leaves a process of about 120 MB. Hold the pool (`coral.osie.io/hold-listener-changes`) before the upgrade on such a region and release it only with the amphorae's memory watched.
- No service's pods restart.

## [0.10.2] - 2026-12-02

A pool's connection limit now reaches only the listeners and load balancers built after it is declared, and an operator can hold Coral's own writes to a pool. Before, a new limit was written to every listener at once, and on 1 GB amphorae that cost OOM kills and dropped sessions.

### Fixes

- **`externalAccess.connectionLimit` never rewrites an existing listener.**
  - Every listener write reloads the load balancer's HAProxy, and the old process keeps running for as long as any of its sessions lasts: about 120 MB at Octavia's default, about 20 MB at 5000. On a lab with two 1 GB amphorae and 29 listeners, a new limit written to every pool Service at once cost 11 OOM kills and 1331 dropped sessions. Written one Service at a time, with 14 listeners whose connections never end, it brought a 1 GB amphora to 39 MB free and needed a failover.
  - Each pool load balancer now records the limit Octavia holds for each of its listeners, in `status.externalAccess.pool[].listenerLimits`, and every Service keeps it. A declared limit reaches the listeners built after it and every listener of a load balancer built after it, a rebuilt one included. On a lab, a load balancer rebuilt with 5000 declared had all 15 listeners at 5000 from creation, about 20 MB per HAProxy process.
  - A listener keeps its limit until it is built again for a reason of its own. Removing the declared limit writes nothing either.
- **`coral.osie.io/hold-listener-changes` holds Coral's own writes to a pool.** Set on a PlatformCluster, it gives no new public endpoint or tenant cluster a listener until it is removed; the services waiting say so. `PoolLoadBalancersHealthy` names who held it, with the annotation's value, and how many sessions Octavia counts open on each load balancer. Octavia counts only each load balancer's current process, not the sessions older processes still hold.
- **Coral does not hold the cloud controller's own writes.** A member node that is drained, deleted or replaced makes the cloud controller rewrite every pool of every load balancer at once. On a lab at Octavia's default under connections that never end, one member leaving cost 6 OOM kills on one 1 GB amphora, 9 on the other and 1109 dropped sessions. This release does not change that. Avoid draining, deleting or replacing a member node of a pool at Octavia's default on 1 GB amphorae; a later release carries the cloud controller and moves members itself.
- `coralctl hub create` and `hub upgrade` warn about each platform cluster whose pool keeps Octavia's default connection limit.
- `coralctl cluster load-balancer replace` refuses while the platform cluster reads `ExternalAccessReady` False, and says why. Before, it rebuilt the load balancer anyway. The cloud controller then built a new one carrying only its keeper's listener, and nothing moved the other listeners onto it, so every public endpoint on it stayed down until the cause was fixed.

### Upgrading

- `coralctl hub upgrade` from 0.10.0 or 0.10.1.
- Arriving records each pool load balancer's listener limits from Octavia and writes nothing. No service is rolled. The PlatformCluster CRD gains `connectionLimit`, `connectionLimitRecordedAt` and `listenerLimits` in each pool load balancer's status.
- Declaring `externalAccess.connectionLimit` after the upgrade writes nothing to existing listeners.
- To go back to 0.10.1: first remove `externalAccess.connectionLimit` and run `coralctl hub create` (this writes nothing), then `coralctl hub upgrade` with coralctl 0.10.2 and `chart: {version: 0.10.1, allowDowngrade: true}`. coralctl 0.10.1 refuses, because the hub's CRDs are newer. 0.10.1 renders the declared limit on every listener, so with none declared it rewrites only the listeners built at a limit, back to Octavia's default.

## [0.10.1] - 2026-11-30

RabbitMQ can be ordered again. From 2026-11-30, 0.10.0 refused every new RabbitMQ order, because its catalogue ended RabbitMQ 4.3's support two months before the vendor does.

### Fixes

- **RabbitMQ 4.3 is offered until 2027-01-31, the end of the vendor's community support.**
  - 0.10.0 gave RabbitMQ 4.3 an end of life of 2026-11-30, and 4.2 had already ended, so from that day no RabbitMQ version was offered and every new order was refused as past its end of life.
  - Running RabbitMQ services were not affected and are not changed by the upgrade.
  - Every other engine's end of life was checked against its vendor's published date, and none changed.
  - Two tests now guard it. One holds every compiled end of life to the vendor's published date. The other fails a month before any app or Kubernetes blueprint would offer no supported version.

### Upgrading

- `coralctl hub upgrade` from 0.10.0. Nothing else to run: no CRD changes, no new names, and no service is rolled.
- A hub on 0.9.x crosses to 0.10 first, as the 0.10.0 notes describe.

### Known issues

- RabbitMQ 4.4 is not offered yet. RabbitMQ 4.3 reaches the end of its community support on 2027-01-31, and a later release adds 4.4 before then.

## [0.10.0] - 2026-11-29

This release gives every published name one meaning, before the API becomes additive-only. An **App** is a catalogue entry, and a **Service** is a running instance of one. A tenant Kubernetes cluster is a Service of the Kubernetes App, so it is created, read and changed under `/v1/services` like every other, and `/v1/clusters` is gone. A request names its `app` and `version` and holds what is asked for in `spec`. There is no order object any more. Names that were metaphors or coined words are replaced by words the reader already knows: a database's `door` is its public endpoint, a balancer is a load balancer, and a held upgrade is waiting.

Every client of the API, every alert route and every dashboard has to change with the hub. A running hub crosses once, during a window in which the API answers no tenant: see [Upgrading](#upgrading).

### What's new

- **Clusters are Services.** `POST /v1/services` with `app: kubernetes` creates a cluster. The calls only a cluster has are under `/v1/services/{id}/kubernetes`: `/node-pools`, `/node-pools/{name}`, `/addons/{name}/upgrade` and `/kubeconfig`. A cluster's own fields are in `spec.kubernetes`.
- **A permission can name one App.** `servicehub:services:<app>:read` and `servicehub:services:<app>:write`, and the same for `credentials` and `metrics`, sit beside the broad pair. The broad pair now reaches clusters too.
- **`status.endpoints` is a list,** with one entry per name the App's blueprint declares, for each way it is published.
- **A name is used once in a project, across clusters and databases.** A create that takes a name already held names the App that holds it.

### Renamed

The renames every client meets:

- **Requests and records:**
  - `engine` → `app`, and `engineVersion` → `version`.
  - Every asked-for field moves into `spec`.
  - `databaseName` → `spec.initialDatabase.name`, and `backupRetention` → `spec.backup.retention`.
  - `recovery.sourceDatabase` → `recovery.sourceService`.
  - `region` is removed from requests, records and filters.
  - `deletionPolicy` is removed from the create request. A body that still sends it is refused.
  - A cluster's sign-in mode is `spec.kubernetes.authentication`.
- **Routes:**
  - `/v1/clusters/...` → `/v1/services/...`.
  - `/v1/metrics/clusters/{id}` → `/v1/metrics/services/{id}`.
  - `/v1/services/{id}/promote` → `/v1/services/{id}/takeover`.
  - On the operator API, `/v1/substrate` → `/v1/platform/clusters`, and `nodepools` → `node-pools`.
- **Scopes:**
  - `servicehub:clusters:read` and `:write` → `servicehub:services:kubernetes:read` and `:write`.
  - `servicehub:clusters:kubeconfig` → `servicehub:credentials:kubernetes:read`.
- **The catalogue:** `orderable` → `available`.
- **Schemas:** `ServiceOrder` and `ClusterOrder` → one schema, `ServiceCreate`.
- **Reasons, alerts, metrics and `coralctl`:**
  - Reasons: `WaitingForDatabase` → `WaitingForService`.
  - Alerts: `CoralOrder*` → `CoralResource*`, and `CoralDatabase*` → `CoralService*`.
  - Metrics: `coral_order_*` → `coral_resource_*`, `coral_database_*` → `coral_service_*`, and the `balancer` label → `load_balancer`.
  - `coralctl hub catalogue` → `coralctl hub catalog`, and `balancer` → `load-balancer`.
  - The full tables come with the crossing guide (see Upgrading).
- **Enum values:** a state or a mode is spelled in PascalCase, as Kubernetes writes them. A condition's severity `ok`, `waiting`, `problem` → `Ok`, `Waiting`, `Problem`, and a finding's severity `REFUSED`, `WARNING`, `NOTE` → `Refused`, `Warning`, `Note`. A value that names a thing, such as an App, a channel or a family, stays lower-case. A client that compares these values must compare the new spelling.
- **Stored kinds:** the `ManagedCluster` kind is gone. A tenant cluster is a `ManagedService` of app `kubernetes`. The fields of `ManagedService`, `App` and the operator's kinds follow the API's names.

### Fixes

- **A new hub installs from scratch again.** A fresh `coralctl hub create` stopped at the bootstrap's `sveltos` step, and every step after it stayed `Pending`: the step read the management cluster's registration before Sveltos's CRDs existed, and treated the answer as a failure. An upgrade never met it. A failed create is resumed by running `hub create` again with this release.
- **A hub's extra controllers join one at a time.** `k0sctl` joined the second and third controller at once. etcd admits one new member at a time, the other retried, and a retry could drop the first member's promotion, so the join never finished. `hub create`, converge and restore now apply with `--concurrency 1`.
- **A fresh hub reads its own token service's name sooner.** It asked for the name before publishing it, and a public resolver kept the empty answer for the zone's negative TTL, up to 30 minutes. It now waits for the bootstrap to publish the name.
- **`hub destroy` no longer waits on the hub's own volumes.** It waited 15 minutes for volumes its own running pods mount, then exited 1 on a cloud it had left clean. Those volumes now go with the hub's machines, and the wait covers only what can go.
- **A dead node no longer holds back new private endpoints.** One node that was down, or whose machine was gone, kept every new private endpoint on its platform cluster waiting for multus on it.
- **A platform cluster's cloud controller may delete a node whose machine is gone.** The chart's role gave it no delete on nodes, so such a node stayed `NotReady` until someone removed it.
- **A private endpoint's pod waits for its node to build the interface it attaches.** Its first attach used to fail and wait on a retry or a replacement. This needs the network agent image of this release (see Upgrading).
- **An unready private endpoint says why.** Its operator message, and the `Healed` event when its pod is replaced, now name which readiness check fails.
- **A cluster held by its platform namespace says what holds it.** Its operator message and a `NamespaceHeld` warning name what the namespace waits on, and the platform cluster's `PoolLoadBalancersHealthy=False` when it is.
- **A new MariaDB gives each member 30 minutes to start.** The operator's default was 50 seconds. On Galera, a member still copying the data was restarted mid-copy, and on a new database its peer then lost quorum, and the operator never recovers a cluster that has never been healthy. The same limit stopped any member that rejoins with a full copy from finishing it. On replication, a member whose first initialisation outlasted it was restarted halfway, and never started again on the data it had half written. Running databases keep the old window (see Upgrading).
- **A Kubernetes cluster says when the cloud refuses one of its servers.** A server Nova put in ERROR, for example with "No valid host was found", read as a pool still building, to the tenant and to the operator. On a full cloud the replacement is refused too, so the cluster read that way for good. Nova's fault is now read in the tenant's project and quoted on the pool and on `NodePoolsReady`, and the tenant reads that the cloud refused a server.
- **A routine retry no longer shows a database Degraded.** An apply that met the engine's operator writing the same object read as a refusal for a minute.
- **Envoy Gateway can be turned on again with the Gateway API add-on.** Sveltos refused its chart's CRDs because the Gateway API add-on had installed them first.
- **No warning about the chart's status on a fresh install.** The wedge check no longer reads a status k0s has not written yet.

### Response changes

- A route this release removed answers `410 Gone`, on every method and every path below it, with type `urn:servicehub:error:route-removed` and a detail naming where its calls went. That covers `/v1/clusters`, `/v1/metrics/clusters/{id}`, `/v1/services/{id}/promote`, `/v1/substrate` and `/v1/platform/clusters/{name}/nodepools`. A client still on the previous names never gets a `404` that it could read as its record being gone. A record that is gone still answers `404` with type `urn:servicehub:error:not-found`.
- A deleting Kubernetes cluster now has `ready: false` and a message. While its resources leave the project, the reason is `DeletingCloudResources` and the message names what is left. Once the project is clean and the platform is still removing it, the new reason is `FinishingDeletion`.
- A private endpoint whose pod waits for its node's interface reads `PrivateEndpointAwaitingMember`.
- A Kubernetes cluster that waits on a server the cloud put in ERROR reads the new reason `ServerRefused` on `ready` and on `NodePoolsReady`, published `terminal: false` and severity `Waiting`, because another server is tried. The phase stays the change in flight (`Provisioning` or `Updating`). Its pool's status carries `scaleFailure`, as a platform cluster's pool does. The operation message adds "the cloud refused to build a server of pool <name>, and another is tried". `ServerFault` is unchanged: it stays the platform cluster's reason, where the machine waits for an operator.

### Upgrading

- **The names cross once, by hand, with downtime.** `coralctl hub upgrade --chart` alone would drop every renamed field. A hub on 0.9.x crosses with the Coral team's crossing tool and guide, which they hand over on request: the manager, the API and the bootstrapper stop, the tool exports and rewrites the stored objects under this release's CRDs, then the chart is upgraded. From the stop to the chart upgrade, the API answers no tenant and nothing reconciles. Services keep running on their platform clusters. Tell every consumer of the API before the window, and switch alert routes, silences, dashboards and key files in the same window. Tenant clusters cross too: each is written as a `ManagedService` of app `kubernetes` under the same name and cluster id, and its machines, control plane and workloads are not touched. Rehearse on a hub that does not serve customers first.
- **Network agent image.** The private-endpoint wait needs the network agent image of this release. Moving `chart.networkAgentImage` to it recreates every private endpoint's pod once: each endpoint stops answering for a few seconds.
- **MariaDB startup window.** Only MariaDBs created or restored by this release get it. A running one gets it once `StartupWindow` is added to its `spec.renderFeatures`. That restarts its members once, one at a time.
- **Disabled-project refusals.** These need the hub's identity to read tenant projects: `admin` on its project, or a Keystone policy override granting `identity:get_project` to a role it holds, with a new application credential (see suspension.md). Without it they stay off, and `DisabledProjectsObserved` says so.

### Known issues

- **MariaDB behind MaxScale stops taking writes for about 2.5 minutes when its primary's pod restarts under the same name.** No acknowledged write is lost, and a primary that moves to another member is not affected. The cause is in MaxScale; see upstream-workarounds.md.
- **The first private endpoint on a node that never ran this release's network agent can still race its interface once.** Coral replaces its pod, as before.

## [0.9.18] - 2026-11-28

`coralctl` is public. Operators install it from [osie/coral-paas](https://github.com/osie/coral-paas) on Linux and macOS, with its install script, Homebrew, or a `.deb` or `.rpm` package, and every download can be checked against a signature. A new connection through a database's public door now stays open for 10 minutes when quiet by default, instead of about 50 seconds, and a tenant can set the limit, a serving database no longer reads as failed when a call goes unanswered for a moment, a database whose allowlist names an address with a network's prefix length now gets its door, and a hub no longer reads Degraded when a download site is slow for a few minutes.

### What's new

- **`coralctl` is published at osie/coral-paas**, for Linux and macOS on amd64 and arm64:
  - `curl -sSfL https://github.com/osie/coral-paas/releases/latest/download/install.sh | sh` checks the download against `SHA256SUMS`, and `SHA256SUMS` against its signature when `cosign` is installed;
  - `brew tap osie/coral-paas https://github.com/osie/coral-paas`, then `brew install osie/coral-paas/coralctl`;
  - a `.deb` and an `.rpm` for Linux amd64 and arm64.
  - Each release is installed all of these ways, on every platform, by the workflow that publishes it.
- **`coralctl version --check`** unpacks the `k0sctl` and `helm` the CLI carries and runs them, so a binary that cannot run on a machine says so before a hub depends on it.
- **`THIRD_PARTY_NOTICES.txt`** comes with every release: the licenses of the open-source software inside `coralctl`.
- **`externalAccess.connectionLimit`** on a platform cluster caps the connections each listener on its pool accepts, and with them how much memory each haproxy process on the pool's balancers takes. Unset, nothing changes and nothing is written. See load-balancers.md.
- **Octavia flavors.** `loadBalancerFlavor` in `hub.yaml` names the flavor the hub's own balancers and every pool are built on, and `spec.externalAccess.flavor` names a pool's own. `coralctl hub create` resolves each and refuses one the project cannot build on. A balancer keeps its flavor until `coralctl hub balancer replace` or `coralctl cluster balancer replace` rebuilds it, and the plan says which flavor it moves to. See load-balancers.md.

### Fixes

- **A quiet connection through a balancer is no longer cut at about 50 seconds.**
  - Before, a quiet connection through a database's public door was cut after about 50 seconds, and TCP keepalives did not prevent it, because the balancer's idle timer watches data. A client's pooled connections died between queries.
  - A door now keeps a quiet connection for 10 minutes by default. `access.idleTimeoutSeconds` sets it per database, from 60 to 6000 seconds. Measured through a door after the upgrade: a session quiet for 300 seconds answered, and one quiet for 660 seconds was cut at about 600.
  - A client that holds a connection quiet for longer, or runs a query that sends nothing for longer, is still cut, so a pool should recycle connections under the limit, or send a periodic query. Keepalives still do not help.
  - Tenant clusters' node listeners, the hub's control-plane listeners and hosted control planes' listeners now keep a quiet connection for an hour, which covers the streams behind `kubectl logs`, `exec` and admission webhooks that were being cut the same way.
  - A connection already open keeps the old limit until it reconnects.
- **An allowlist entry is kept as the network it names.**
  - Before, an order whose allowlist read `203.0.113.77/24` was accepted, but Kubernetes refused the database's Service, so the order waited in `Provisioning` with no door, and the door alert blamed the cloud.
  - `access.allowedCIDRs` and `access.privateEndpoint.allowedCIDRs` are now stored and answered as the network: `203.0.113.0/24`. An IPv4 range written as IPv6 becomes its IPv4 form, and two entries naming one network are kept once.
  - A bare address with no prefix length is still refused. The private endpoint's allowlist is now checked when the order is taken too.
  - A database stored before this release with such an entry gets its door without being edited.
- **The download hosts are checked before an install, not every 15 seconds.**
  - The hub checked every download host on every pass, forever. A host that was slow for a few minutes, which some chart hosts are at the top of each hour, made the hub read `Degraded` and paused its bootstrap steps, on a hub that had been converged for weeks. It also sent tens of thousands of requests a day to other people's servers.
  - Now a first install, a new release and a restarted controller each wait for every host, as before, and nothing is sent after that. `EgressReady` holds what that check found.
  - A failed check now logs the hosts and the error once, and the recovery once.
  - `status.baseline.appliedAt` no longer moves after a failed pass.
- **A private endpoint no longer reads as failed when nobody answered.**
  - Before, one refused connection from the hub's own API during a controller restart, or one cloud read that timed out, turned a serving database `Degraded` with `PrivateEndpointUnavailable`, a terminal reason that blames the cloud.
  - Now a failed call that got no answer (a refused connection, a timeout, a 5xx or a 429) reads `AccessResolved=False` with the new `PrivateEndpointRetrying`, published `terminal: false`. The endpoint serves as built, `Ready` holds, the phase does not move, and the pass tries again within a minute.
  - A failure the cloud or the order refused still reads `PrivateEndpointUnavailable`.
  - The new alert `CoralPrivateEndpointRetrying` warns an operator when it lasts 15 minutes.
- **`TenantProjectUnreachable` no longer turns a serving database `Degraded`.** It holds the phase, as `PrivateEndpointRetrying` does, and the same alert covers it.
- **One member between restarts no longer reads as an address nobody serves.**
  - A database that was serving is read twice, a minute apart, before it reads `EndpointNotServed`. Between the two it reads `EndpointsServing=Unknown` and the phase does not move. A real fault therefore shows about a minute later.
  - A published Service that is missing is still reported on the first read.
- **The hub's manager no longer reads its Keystone client unguarded while it starts.** Since 0.9.16 the reader of disabled projects resolves that client at the same moment, from its own goroutine. No effect was seen on a running hub; the race detector found it in a test.
- **A Designate call that never answers no longer stalls DNS publishing.**
  - Before, the Designate client had no timeout and ignored the cloud's CA bundle. One call left on a dead connection held a hub's bootstrap for 16 minutes, and the hub read `Degraded` all that time. The same publisher serves every database, private endpoint and tenant cluster, and tenant clusters are reconciled by one worker, so one stuck call stalled all of them.
  - Designate now uses the same client as every other OpenStack call: the cloud's TLS settings and a 30-second bound per call.
- **A webhook that does not answer for a moment no longer turns the hub `Degraded`.** The identity step reads it as still running and tries again on the next pass. An apply the cluster refuses still fails.
- **A database no longer reads `Updating` when Sveltos puts back what it already delivered.**
  - Before, the MariaDB operator wrote the position each backup reached as an annotation on the backup object Coral delivers. Sveltos counted that as drift and applied the profile again, and while it did, the database read `Updating` for about ten seconds, every day at its backup time.
  - A profile Sveltos applies again with the same content it last delivered now keeps the database `Ready`. New content still reads `Updating` until it lands, and a profile the platform cluster refuses still fails.
  - It covers any controller that writes on what Coral delivers, not only MariaDB's.
- **Sveltos's register Job no longer runs every four minutes.** It is created only when the management cluster is not registered or Sveltos cannot reach it. Before, it ran around the clock and replaced the management cluster's credential each time; Sveltos renews that credential by itself.
- **Running `coralctl hub create` again no longer stops at the hub's router on newer OpenStack.**
  - Before, a second run read Neutron's refusal of a subnet the router already holds by its words. Neutron 2025.1 words it differently, so every second run failed there, including the one this upgrade asks for.
  - Now it asks Neutron whether the router already has a port on the subnet, and attaches only when it does not.
- **A `region` the chart cannot take is refused before anything is built.**
  - Before, `region: RegionOne` built the network, the balancers, the machines and k0s, and then the chart refused it.
  - `region` is the hub's own key: lowercase letters, digits and dashes. The cloud's region name comes from the clouds.yaml, so a cloud whose region is `RegionOne` takes a key like `regionone`.
- **A platform cluster on a hub that issues its own certificates gets a cloud controller and volumes.**
  - Before, with `certificates: privateCA`, the token proxy beside a platform cluster's cloud controller and Cinder CSI controller was never given the hub's CA. It refused the token service's certificate, both crash-looped, and the cluster got no load balancers and no volumes, so no database could be served.
  - Each platform cluster now gets the CA as ConfigMap `kube-system/osie-sts-ca` before its cloud controller is installed, and the token proxy is given it whenever the hub issues privately. A hub whose token service has a public certificate passes nothing, as before.
- **Tenant clusters and databases on a hub that issues its own certificates get their kubeconfigs and credentials.**
  - Before, with `certificates: privateCA`, each platform cluster's tenant relay refused the hub's token service certificate when it fetched the hub's keys. It then refused every call from the hub, so no tenant cluster got a kubeconfig and no database user got a password.
  - The relay now gets the CA as ConfigMap `coral-tenants/osie-sts-ca` and trusts it beside the system's authorities.
  - The relay's log and the cluster's condition now name a failed key fetch, where they said only that a key was missing.
- **A relay that refuses the hub's token no longer marks a new tenant cluster `Refused`.** That is the hub's side failing and not an answer about the order, so a cluster that has never served reads `Provisioning`, and one that has reads `Degraded`, with `Ready=False` naming the refusal. Reading a database's credentials then answers `503`, as when the platform cluster does not answer.
- **A client-cert cluster whose project grants nothing no longer reads as failing.** Before, every client-cert cluster in a project with an access policy carried `AccessPolicyDelivered=False/AccessGrantsNotEnforced`, published `terminal: true` and severity `problem`, even when the policy had no grants, so a portal told its tenant something had gone wrong. With no grants it now reads `True`. With grants it still says they are recorded and not applied, because that mode signs everyone in with one administrator certificate.
- **A new hub installs from scratch again.** A fresh `coralctl hub create` stopped at the bootstrap's `sveltos` step, and every step after it stayed `Pending`: the step read the management cluster's registration before Sveltos's CRDs existed, and treated the answer as a failure. An upgrade never met it. A failed create is resumed by running `hub create` again with this release.
- **A hub's extra controllers join one at a time.** `k0sctl` joined the second and third controller at once. etcd admits one new member at a time, the other retried, and a retry could drop the first member's promotion, so the join never finished. `hub create`, converge and restore now apply with `--concurrency 1`.
- **`hub destroy` no longer waits on the hub's own volumes.** It waited 15 minutes for volumes its own running pods mount, then exited 1 on a cloud it had left clean. Those volumes now go with the hub's machines, and the wait covers only what can go.

### What's limited now

- **A database's public door changes at most once a minute.** A change to `access.allowedCIDRs`, `access.idleTimeoutSeconds` or the exposure within a minute of the last one answers `429` with `Retry-After` and the finding `DoorChangeTooSoon`, because each change reloads a balancer other databases share. An edit that changes nothing about the door is never limited, and neither is one that only removes access: closing the door, or dropping allowlist entries.

### Response changes

- New field `access.idleTimeoutSeconds`: optional, 60 to 6000, and refused on an order with no public door. Reads answer the limit in force on a database with a door, the default included. An edit that omits it keeps what is stored, and an edit that restates it changes nothing. A restored copy keeps its source's value.
- `PATCH /v1/services/{id}` can answer `429`, new reason `DoorChangeTooSoon`.
- New reason `PrivateEndpointRetrying` on `AccessResolved` and on `status.reason`: `terminal: false`, `fault: false`, severity `waiting`. A `Ready` database can carry it, and `TenantProjectUnreachable` too.
- `EndpointNotServed` is now published `fault: false`. It was `fault: true` while its sentence said an operator has to resolve it.
- `POST /v1/services` and `PATCH /v1/services/{id}` store and answer `access.allowedCIDRs` and `access.privateEndpoint.allowedCIDRs` as networks: an entry may come back different from how it was sent. A retry of the same request body is still the same request.

### Upgrading

- Install `coralctl` 0.9.18 from osie/coral-paas, then run `coralctl hub upgrade --chart 0.9.18`. It restarts the hub's own controllers. No database pod, node or tenant control plane restarts, and an allowlist already written as networks renders exactly as before.
- **Every platform cluster gains ConfigMap `kube-system/osie-sts-ca`**, empty on a hub whose token service has a public certificate. On a hub with `certificates: privateCA`, each platform cluster's cloud controller and Cinder CSI controller restart once to take the CA, and so does its tenant relay, which gains ConfigMap `coral-tenants/osie-sts-ca`.
- **Sveltos moves from 1.15.0 to 1.17.0**, on the hub and on every platform cluster that runs the managed-Kubernetes plane. Its controllers restart once, and so does the drift-detection-manager each managed cluster has. Its CRDs only gain fields.
  - Sveltos 1.17 reads what a namespaced Profile references from the Profile's own namespace only. Each database's Profile reads its blueprint, so every database blueprint is now also written to `coral-platform`, beside the database Profiles, and each database's Profile reads it there. Without this, no database's profile could be delivered after the upgrade.
- **Upgrade in a quiet window: every public door's listener and every tenant cluster's node listener change.**
  - Each of those Services gains two annotations, so the cloud controller updates its listeners, and the manager raises each hosted control plane's listeners on its next publish.
  - Each update reconfigures the balancer the listener sits on, once per listener, and every listener on that balancer is reloaded with it, so a balancer shared by many doors is reconfigured many times. Public databases may read `Updating` while this happens.
  - On a running pool of two balancers with 23 listeners, the updates took about 12 minutes. The cloud controller writes several Services at once, the balancer takes one at a time and refuses the rest, and the refused ones back off.
  - **An update can cut every connection through its balancer.** Each reload leaves the old haproxy process running while it holds connections, and on that pool one update in 23 ran the amphora out of memory: every connection through that balancer ended and new ones were refused for about a second. Until 0.9.18 nothing set a limit that would prevent it, and any burst of door changes, orders or deletes could do the same. Read load-balancers.md before you upgrade, and set `externalAccess.connectionLimit` or move the pool to a larger flavor if your balancers are small.
  - A connection already open keeps the old limit until it reconnects. Only a new connection gets the new limit.
- **Run `coralctl hub create -f hub.yaml` once afterwards for the hub's own listeners.** `hub upgrade --chart` does not touch them, so until this runs the hub keeps its 50 seconds. It reconfigures the balancer in front of the hub's own apiserver, so leader-elected controllers may restart. On a hub built before its second balancer existed, hosted control planes publish onto that same balancer, so the manager's raise lands in front of the hub's apiserver too, until `hub create` is re-run.

[0.10.4]: https://github.com/osie/coral-paas/releases/tag/v0.10.4
[0.10.3]: https://github.com/osie/coral-paas/releases/tag/v0.10.3
[0.10.2]: https://github.com/osie/coral-paas/releases/tag/v0.10.2
[0.10.1]: https://github.com/osie/coral-paas/releases/tag/v0.10.1
[0.10.0]: https://github.com/osie/coral-paas/releases/tag/v0.10.0
[0.9.18]: https://github.com/osie/coral-paas/releases/tag/v0.9.18
