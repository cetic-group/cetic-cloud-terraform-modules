# Changelog

All notable changes to `cetic-cloud-terraform-modules` are documented here.
Format suit [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) ; le projet
suit [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added

- `storage/bucket` : variable et output `encryption_mode` (défaut `null` : le mode
  existant est conservé, `none` à la création, et le vrai mode d'un bucket
  importé ; `sse_c` = clé fournie par le client à chaque requête, que CETIC ne connaît
  pas et ne peut pas récupérer) (cetic-cloud-platform#1995). Choisi à la
  création : fixer une valeur différente de l'existante remplace le bucket et
  supprime ses fichiers ; copiez-les d'abord. Un bucket
  `sse_c` est toujours privé : `is_public = true` est refusé au plan.
  Suppose la version du provider qui ajoute `encryption_mode` (supposée
  `>= 7.9.0`, prochaine version mineure, à confirmer à la publication).
  **Exigence de version : ce module exige désormais le provider
  `cetic-group/ccp` `>= 7.9.0`** (au lieu de `>= 7.6.0`) ; les utilisateurs d'un
  provider plus ancien doivent rester sur la version précédente du module. Les
  autres modules et landing zones déclarent toujours `>= 7.5.0` : l'entrée
  0.39.0 (alignement « sur toutes les déclarations ») ne vaut plus pour ce
  module.

## [0.41.0]

Provider `cetic-group/ccp` **`>= 7.6.0`** inchangé. Corrections du module
`managed/k8s-cluster` relevées par cetic-cloud-platform#2004 ; **breaking** :
`k8s_version` devient requis (voir *Changed*).

### Fixed (cetic-cloud-platform#2004)

- `managed/k8s-cluster` : `os_template_key` vaut par défaut la clé dérivée de
  `k8s_version` (`kube-v1-34-8` pour `1.34.8`) — le défaut `null` était passé
  tel quel à un attribut requis du provider et faisait échouer le plan — et
  n'est plus lue qu'à la création (`ignore_changes`) : l'API la réécrit à
  chaque montée de version, et une clé d'une autre forme que `kube-vX-Y-Z`
  (celle des anciens exemples, `kube-v1-34-8-flatcar`) face à la clé dérivée
  planifiait encore le remplacement du cluster ; `ingress_controller_scope` :
  écart de défaut avec la ressource documenté et conservé (le changer
  basculerait les clusters existants).
- `landing-zones/k8s-platform` et exemple `scheduled-shutdown` : clé dérivée,
  `k8s_version` explicite.

### Changed

- **Breaking** : `k8s_version` devient requis (sans défaut) dans
  `managed/k8s-cluster` et `landing-zones/k8s-platform`, au format `X.Y.Z` sans
  « v ». L'ancien défaut `v1.31.4` ne correspondait à aucun build et l'API
  refuse le « v » à la création : un appelant qui l'omettait échouait déjà,
  mais doit maintenant passer la valeur.
- Les `k8s_version` de pool (`initial_pool`, `additional_pools`) sont
  validées au format `X.Y.Z`, avec un « v » initial toléré (`v1.30.4` reste
  accepté, comme par le provider : l'API le retire sur les pools sans diff
  d'état).

## [0.40.0]

Aligné sur le provider `cetic-group/ccp` **`>= 7.6.0`** (publié le 24/11) : plans CCKS,
montées de version séparées, maintenance et SSO (cetic-cloud-platform#2143).

### Added

- `managed/k8s-cluster` : variable `plan` (`starter`, `standard` ou `pro`,
  `null` par défaut). `standard` ↔ `pro` se change en place, `starter` ↔ un
  plan payant recrée le cluster. `null` : le plan découle de `tier` à la
  création (sinon `starter`) et le plan courant est conservé ensuite.
- `managed/k8s-cluster` : variable `maintenance` (`auto_patch`,
  `auto_mineure`, `auto_majeure`, `fenetre`, `dates_gel`, optionnelle).
  `null` par défaut : les réglages de la plateforme ne sont pas gérés et un
  réglage posé depuis la console n'est pas touché.
- `managed/k8s-cluster` : variable `oidc` (SSO OIDC de l'apiserver,
  optionnelle). `null` par défaut : pas de SSO ; retirer le bloc supprime le
  SSO.
- `managed/k8s-cluster` : outputs `plan`, `etcd_volume_gb`,
  `node_ip_block_size` et `current_k8s_version` (version réellement
  exécutée par le control plane).
- `managed/k8s-cluster` : variable `timeouts` (`create`, `update`,
  `delete`, optionnelle) passée au bloc `timeouts` du cluster.
- `landing-zones/k8s-platform` : variables `k8s_plan`, `k8s_maintenance`,
  `k8s_oidc`, `k8s_timeouts`, `initial_pool_k8s_version` et outputs `cluster_plan`, `cluster_current_k8s_version`,
  `cluster_etcd_volume_gb`, `cluster_node_ip_block_size`.

### Changed — BREAKING

- **Provider `>= 7.6.0`** (au lieu de `>= 7.5.0`) — cascade sur toutes les
  déclarations du dépôt (`versions.tf` des modules et landing zones,
  `providers.tf`, exemples, Quick Start du README). Un lock file
  (`.terraform.lock.hcl`) figé en 7.5.x impose `terraform init -upgrade`.
- `managed/k8s-cluster` : monter `k8s_version` ne met plus à jour que le
  control plane (changement plateforme de #2143). Un pool sans `k8s_version`
  propre en prend la version à la création seulement et ne suit plus : monter
  ensuite `initial_pool.k8s_version` et `additional_pools[*].k8s_version`
  (possible dans le même apply : control plane puis pools).
  `landing-zones/k8s-platform` : nouvelle variable `initial_pool_k8s_version`
  pour monter le pool initial.

### Changed

- `managed/k8s-cluster` : `tier` vaut `null` par défaut (au lieu de `dev`) et
  n'est transmis au provider que s'il est fourni. Aucun changement de
  comportement : un cluster créé sans `tier` reste `starter` (l'ancien `dev`),
  une configuration qui ne renseigne que `tier` garde le même plan. Idem pour
  `k8s_tier` de `landing-zones/k8s-platform`.
- `managed/k8s-cluster` : l'output `tier` est dérivé de `plan` (même valeur,
  sans l'avertissement de dépréciation du provider).

### Deprecated

- `managed/k8s-cluster` : variable et output `tier` — utiliser `plan`
  (`dev` → `starter`, `prod` → `standard`). Renseigner `plan` et `tier` avec
  des topologies différentes est refusé.
- `landing-zones/k8s-platform` : variable `k8s_tier` et output `cluster_tier`
  — utiliser `k8s_plan` et `cluster_plan`.

## [0.39.0]

Aligné sur le provider `cetic-group/ccp` **`>= 7.5.0`** (publié le 15/11), qui
apporte le bloc `versioning` de `ccp_object_bucket` — cascade sur toutes les
déclarations du dépôt.

### Added

- `storage/bucket` : variable `versioning` (`status` = `Enabled` ou `Suspended`,
  `noncurrent_version_expiration_days` de 1 à 3650, optionnelle) et output
  `versioning` (cetic-cloud-platform#1923). `null` par défaut : le versionnage
  n'est pas géré et un réglage posé depuis la console ou le CLI n'est pas
  touché. Jamais désactivé : repasser à `null` arrête la gestion, le bucket
  garde son versionnage.
  Sur un bucket déjà versionné hors plateforme, la première prise en charge
  pose la durée renseignée (30 jours par défaut) et efface les versions plus
  anciennes ; le plan du provider l'annonce.

### Changed — BREAKING

- **Provider `>= 7.5.0`** (au lieu de `>= 7.3.2`) — cascade sur toutes les
  déclarations du dépôt (`versions.tf` des modules et landing zones,
  `providers.tf`, exemples, Quick Start du README). La 7.5.0 apporte le bloc
  `versioning` de `ccp_object_bucket` (terraform-provider-ccp#113). Concerne
  tous les utilisateurs de `storage/bucket`, même sans versionnage : un
  provider plus ancien refuse le module (« Unsupported block type »), même
  avec `versioning = null`.

### Deprecated

- `network/vpc` : l'output `egress_ip_type` vaut toujours `null` et sera
  retiré à la prochaine version majeure. La plateforme ne communique plus le
  type de l'IP de sortie dédiée, qu'elle attribue et gère
  (cetic-cloud-platform#1977). L'output ne lit plus l'attribut
  `ccp_vpc.egress_ip_type`, déprécié par le provider : plus d'avertissement
  de dépréciation au plan des appelants.

## [0.38.0]

Aligné sur le provider `cetic-group/ccp` **`>= 7.3.2`** — cascade sur toutes
les déclarations du dépôt (`versions.tf` des modules et landing-zones,
`providers.tf`, exemples et Quick Start du README). La 7.3.2 porte aussi les
changements préparés pour une 7.4.0 jamais publiée.

### Changed — BREAKING

- **Terraform `>= 1.9`** (au lieu de `>= 1.7`) pour `atomic/application-gateway`,
  `atomic/appgw-listener`, `atomic/appgw-route`, `managed/application-gateway`,
  `exposure/web-app-with-appgw` et les landing zones `basic-web-app` et
  `web-app-with-tls` (validations croisées entre variables). Les autres
  modules restent sur `>= 1.7`.
- **Provider `>= 7.3.2`** sur tous les modules. Le provider 7.3.2 rend
  `cache_size_mb` et `cache_max_object_kb` de `ccp_application_gateway` en
  lecture seule et passe `data.ccp_pricing` en montants décimaux ou `null`
  (aucun module de ce dépôt ne les assignait ni ne les lisait). Les providers
  7.3.1 et antérieurs peuvent signaler des résultats incohérents avec l'API de
  cache par plan déjà en production.
- Modules **AppGW** : `cache_enabled` (défaut `false`) et `cache_mode` des
  routes (défaut `"off"`) sont désormais envoyés explicitement. Un cache activé
  hors Terraform (console, CLI) sur une passerelle gérée par ces modules est
  désactivé au prochain apply : positionner `cache_enabled = true` et le
  `cache_mode` voulu avant la mise à jour.

### Added

- Cache HTTP des **Application Gateways** (`atomic/application-gateway`,
  `managed/application-gateway`, `exposure/web-app-with-appgw`, landing zones
  `basic-web-app` et `web-app-with-tls`) : activation `cache_enabled` par
  passerelle, politiques par route (`cache_mode`, `cache_default_ttl_s`,
  `cache_max_ttl_s`, `cache_bypass_cookies`, `cache_debug_headers`) dans
  `atomic/appgw-route` et les modules composés. Les dimensions sont fixées par
  le plan et exposées en outputs seulement (`cache_size_mb`,
  `cache_max_object_kb`, `cache_effective_size_mb`, `cache_size_limit_mb`).
  Supplément tarifaire `appgw_cache` publié au catalogue (#1746).
- `replica_count` (`1` sans redondance, `2` haute disponibilité, défaut `2`) sur
  les modules AppGW et `exposure/load-balancer`, `appgw_replica_count` et
  `lb_replica_count` sur les landing zones ; output `replica_count`. Le changer
  remplace la ressource ; les passerelles existantes sont lues à `2` et ne sont
  pas remplacées par la mise à jour (#1748).
- Politiques d'accès typées des **Application Gateways** : `l4_policy`,
  `l7_policy` et `client_ip_policy` sur la passerelle, `l7_policy` sur
  `atomic/appgw-listener` et `atomic/appgw-route`, `listener_l7_policies`
  (par hostname) et `routes[*].l7_policy` dans les modules composés,
  `appgw_l4_policy`, `appgw_l7_policy` et `appgw_client_ip_policy` sur la
  landing zone `basic-web-app`. `null` ou omis conserve la politique distante,
  `{}` l'efface. Outputs `security_revision` et `access_policy_state`. Exige
  une plateforme annonçant les politiques d'accès v1 (#1828).
- Module **`storage/bucket`** : variable `cors_rules` (règles CORS du bucket,
  liste ordonnée, vide par défaut = CORS non géré).
- Module **`network/vpc`** : variable `dedicated_egress_ip` (IP publique de
  sortie dédiée, défaut `false` = sortie partagée avec port TCP 25 sortant
  bloqué, modifiable en place) et outputs `dedicated_egress_ip`, `egress_ip`,
  `egress_ip_type` et `egress_ip_status`. Repasser l'option à `false` rend l'IP
  au pool immédiatement (#1734).
- Module **`managed/database/pg`** : variables `allowed_extensions`,
  `preload_libraries` et `cron_database` (modifiables en place, défaut `null` =
  réglages existants inchangés) et outputs `extensions_available` et
  `extensions_status`.

### Changed

- CI : les workflows tournent aussi sur les push et pull requests vers
  `develop` ; actions `actions/checkout` v7.0.1, `hashicorp/setup-terraform`
  v4.0.1 et `terraform-linters/setup-tflint` v6.3.2.

## [0.37.0]

### Added

- Module **`atomic/schedule`** : variables `starts_on` et `ends_on` (période de
  validité, dates incluses `AAAA-MM-JJ` lues dans le fuseau du planning) et
  output `ended_at`. Le module exige le provider `cetic-group/ccp` **`>= 7.2.0`**.
  Les autres modules restent sur `>= 7.0.0`.

## [0.36.0]

Aligné sur le provider `cetic-group/ccp` **`>= 7.0.0`** — cascade sur toutes
les déclarations du dépôt.

### Removed — BREAKING

- Module **`atomic/ipaas-pool`** : la ressource `ccp_ipaas_pool` est retirée du
  provider v7.0.0.
- Outputs **`proxy_secondary_vmid`** et **`proxy_secondary_node`** du module
  `managed/k8s-cluster`, et champs `vlan_id` / `sdn_type` de l'output `vpc` du
  module `network/vpc` : attributs retirés du provider v7.0.0.
  `proxy_vip_vnet` est conservé.

### Changed

- Documentation harmonisée.

## [0.35.0]

Aligné sur le provider `cetic-group/ccp` **`>= 6.3.0`** — cascade sur les **50
déclarations** du dépôt (44 `versions.tf` des modules et landing-zones, les
`providers.tf` des landing-zones, les `main.tf` des exemples et le Quick Start
du README). Le plancher était hétérogène : `>= 6.0.0` dans les `versions.tf`,
mais encore `>= 5.0.0` dans le README et cinq fichiers d'exemples et de
landing-zones.

### Added — module `network/dns-zone` (DNS privé)

- Nouveau module **`modules/network/dns-zone`** : une zone DNS **répondue
  uniquement dans le réseau privé du client**, et ses enregistrements. Enveloppe
  `ccp_dns_zone` + `ccp_dns_record` (`for_each`).
  Inputs : `name`, `vpc_id` (le **réseau privé**, pas un sous-réseau), `tier`
  (`dev`/`prod`, `null` = défaut plateforme), `default_ttl` (`null` = réglage
  plateforme), `dnssec_enabled`, `wait_for_verification`, `records`
  (`map(object({name, type, ttl?, records}))`, indexé par une clé libre).
  Outputs : `id`, `name`, `status`, `resolver_addresses`, `resolver_endpoints`,
  **`resolver_by_vnet`**, `resolver_tier`, `resolver_status`, `ns_hostname`,
  `ownership_challenge`, `record_ids`, `record_fqdns`.

Trois points portés par le module, parce qu'ils ne se devinent pas :

- **`resolver_by_vnet`** (sous-réseau → adresse) est la sortie à consommer. Le
  serveur de noms pose une adresse dans CHAQUE sous-réseau du réseau privé :
  elles répondent toutes les mêmes zones, mais chacune n'est joignable que
  depuis le sien. Une adresse prise dans le mauvais réseau ne répond pas, et la
  panne se lit comme une panne du service DNS.
- **`tier` et `default_ttl` ont `null` pour défaut**, jamais une valeur figée :
  le réglage de la plateforme reste vivant. ⚠️ `tier` est une propriété du
  **réseau** — toutes les zones d'un `vpc_id` partagent leur serveur, donc son
  niveau ; en demander un autre est refusé (409).
- **`NS` est rejeté au plan.** Celui de l'apex est posé par la plateforme et en
  lecture seule ; ailleurs c'est une délégation qu'une zone privée refuse (422).

⚠️ **Les machines reçoivent le serveur de noms à leur CRÉATION.** Poser une zone
sur un réseau déjà peuplé ne la rend pas visible depuis les machines
existantes : déclarer la zone avant les machines est l'ordre qui marche.

6 runs `tftest` en `mock_provider` : réglages laissés à la plateforme, zone avec
enregistrements, et quatre refus au plan (`NS`, enregistrement sans valeur, TTL
hors bornes, `tier` inconnu).

### Changed — plancher provider `>= 6.3.0`

Le provider `v6.3.0` livre le DNS privé (`ccp_dns_zone`, `ccp_dns_record`), la
messagerie hébergée (`ccp_email_*`) et la documentation des réseaux isolés
(cetic-group/terraform-provider-ccp#66). Le bump n'est posé qu'**après**
publication effective sur le Registry — la leçon de [0.33.0] : un plancher
pointant une version inexistante casse `terraform init` sur TOUS les modules,
pas seulement ceux touchés.

## [0.34.0]

Aligné sur le provider `cetic-group/ccp` **`>= 6.0.0`** (contrainte homogène des 42 modules depuis [0.33.0] ; le provider publie `ccp_schedule` en série v6.x). La ressource `ccp_schedule` est additive.

### Added — module `atomic/schedule` (planificateur marche/arrêt)

- Nouveau module **`modules/atomic/schedule`** : wrapper 1-1 autour de
  `ccp_schedule`. Éteint une ressource cible pendant des **fenêtres OFF
  hebdomadaires** et la rallume en dehors (économie sur les charges non-prod).
  Cible polymorphe via `resource_type` (`vm`, `container`, `vm_scale_set`,
  `container_scale_set`, `ccks_node_pool`, `db_instance`) + `resource_id`.
  Inputs : `name`, `resource_type`, `resource_id`, `windows` (Required — liste
  d'objets `{ start_day, start_hour, end_day, end_hour }`, ≥ 1), `timezone`
  (défaut `Europe/Paris`), `enabled` (défaut `true`). Validations : jours
  `0..6`, heures pleines `0..24`, ≥ 1 fenêtre. Outputs : `id`, `current_state`,
  `last_transition_at`, `estimated_monthly_fee_cents`.
- **`resource_type` / `resource_id` immuables** (force replace) ; `name`,
  `timezone`, `enabled`, `windows` mutables in-place. Syntaxe `windows` =
  `ListNestedAttribute` (`windows = [ { ... } ]`, pas des blocs).
- `landing-zones/basic-web-app` : nouvelles variables passthrough **opt-in**
  `schedule_windows` (défaut `[]` = aucun planning, rétro-compatible),
  `schedule_timezone`, `schedule_enabled`. Quand `schedule_windows` est non
  vide, un `ccp_schedule` (`resource_type = "container"`) est créé par instance
  app. Nouveaux outputs `schedule_ids` et
  `schedule_estimated_monthly_fee_cents`. 3 runs `tftest` ajoutés
  (`no_schedule_by_default`, `schedule_off_nights_and_weekends`,
  `rejects_invalid_schedule_day`).
- Nouvel **exemple `examples/scheduled-shutdown`** : VM + VM scale set + pool de
  nodes CCKS éteints nuits + week-ends via le module `atomic/schedule`.

## [0.33.0]

**Contrainte `versions.tf` bumpée à `>= 6.0.0`** sur les **42 modules** — la
feature (`disk_gb`/`storage_gb` Optional + resize grow-only) est livrée par le
provider `cetic-group/ccp` **v6.0.0** (PR terraform-provider-ccp#58), publié sur
le Registry. Le provider est passé directement de `v5.4.0` à `v6.0.0` (major) ;
`v5.5.0` n'a jamais existé — le plancher `>= 5.5.0` posé initialement provoquait
donc `terraform init` : `no available releases match the given constraints`. Le
plancher correct est **`>= 6.0.0`** (première version publiée exposant `disk_gb`
en Optional).

### Added — dimensionnement disque/stockage à la carte (`disk_gb` / `storage_gb`, #577/#578)

- Nouvelle variable **`disk_gb`** (Optional, `number`, défaut `null`) sur
  `compute/container`, `compute/vm`, `compute/container-scale-set` et
  `compute/vm-scale-set` : taille du disque racine (ou de chaque réplica pour
  les scale sets) en GB. `null` = taille par défaut du plan (`plan`).
  **Grow-only** : augmenter la valeur redimensionne le disque en place ; une
  valeur inférieure à la taille courante est refusée par l'API (422). Câblée
  directement sur l'attribut `disk_gb` de la resource (Optional+Computed côté
  provider). Nouveaux outputs `disk_gb` sur `compute/container-scale-set` et
  `compute/vm-scale-set` (parité avec `compute/container`/`compute/vm`, qui
  l'exposaient déjà en output Computed-only).
- `managed/k8s-cluster` : la même variable `disk_gb` est ajoutée à l'objet
  **`initial_pool`** et à chaque entrée de la map **`additional_pools`** —
  taille du disque racine des **workers** de ce pool, indépendante du disque
  du control plane. Même sémantique grow-only. Nouvel output
  **`additional_pool_disk_gb`** (map nom de pool → taille effective, miroir de
  `additional_pool_k8s_versions`).
- `managed/registry` : nouvelle variable **`storage_gb`** (Optional, `number`,
  défaut `null`) — quota de stockage de la registry. `null` = défaut
  plateforme. Grow-only. Nouvel output `storage_gb` (quota effectif, distinct
  de `storage_used_gb` déjà existant).
- Exemples mis à jour : `compute/vm` (README), `compute/container-scale-set`
  (README), `compute/vm-scale-set` (README), `managed/k8s-cluster` (README,
  `initial_pool.disk_gb` + `additional_pools.*.disk_gb`), `managed/registry`
  (README), et `landing-zones/basic-web-app` (le container applicatif fixe
  `disk_gb` au-delà du défaut du plan).
- Tests `tftest` ajoutés : `compute/vm` (`disk_gb_passthrough`),
  `compute/vm-scale-set` (`disk_gb_passthrough`), `managed/k8s-cluster`
  (`initial_pool_disk_gb_passthrough`, `additional_pool_disk_gb_passthrough`),
  `managed/registry` (`storage_gb_passthrough`).

Le provider **v6.0.0** rend `disk_gb` **Optional** (mutable in-place, grow-only)
sur `ccp_vm_instance`/`ccp_container_instance` et ajoute `disk_gb` sur les
scale-sets + le node pool K8s, ainsi que `storage_gb` sur la registry. Avec le
plancher corrigé à `>= 6.0.0`, `terraform init`/`validate`/`test` passent au vert
sur tous les modules touchés (`compute/*`, `managed/k8s-cluster`,
`managed/registry`, `landing-zones/basic-web-app`). `terraform fmt -recursive`
reste propre.

## [0.32.0]

Nouveau module **`network/vpc-peering`**, wrappant la resource
`ccp_vpc_peering` (peering VPC↔VPC, pendant de `network/vnet-peering` pour les
VNets). Variables `vpc_a_id`/`vpc_b_id`, outputs `id`/`status`. Contrainte
provider inchangée `>= 5.0.0`. **Shippé en avance de phase** : `ccp_vpc_peering`
n'existe pas encore côté Registry à ce commit, donc pas de `tests/` (rien de
mockable tant que la resource n'est pas définie) ; `terraform validate` sur ce
module reste rouge jusqu'à la release provider correspondante. Entrée de
rattrapage — absente à tort du CHANGELOG initial (commit `0eff084`, tag
`v0.32.0` déjà posé sur `main`).

## [0.31.0]

Aligné sur le provider `cetic-group/ccp` **v5.0.0** (la contrainte reste
`>= 5.0.0` — les nouveaux attributs CCKS ci-dessous font partie de la série v5.0.0).

### Added — choix de l'OS des nodes + version Kubernetes par pool (`managed/k8s-cluster`)

- Nouvelle variable **`os_image`** (Optional, défaut `null`) sur
  `managed/k8s-cluster` : famille de système d'exploitation des nodes du cluster
  — `flatcar` (défaut plateforme), `ubuntu` ou `rocky9`. **Immuable** (recrée le
  cluster). Câblée sur `ccp_k8s_cluster.os_image`. Validation
  `flatcar|ubuntu|rocky9` (ou `null`). Nouvel **output `os_image`** (famille
  effective lue en retour).
- Champ **`k8s_version`** ajouté à l'objet **`initial_pool`** (Optional) et à
  chaque entrée de **`additional_pools`** (Optional) : version Kubernetes des
  **workers** de ce pool. Omis = hérite de la version du **plan de contrôle**
  (la variable `k8s_version` du cluster, dont le sens est désormais explicitement
  « plan de contrôle »). Doit rester `<=` à la version du plan de contrôle.
  Mutable (montée de version rolling, **pas** de recréation du pool). Câblé sur
  `ccp_k8s_cluster.initial_pool.k8s_version` et `ccp_k8s_node_pool.k8s_version`.
  Nouveaux outputs **`k8s_version`** (plan de contrôle) et
  **`additional_pool_k8s_versions`** (map nom de pool → version worker effective).
- `landing-zones/k8s-platform` : nouvelle variable passthrough **`os_image`**
  (+ output `cluster_os_image`) ; l'objet `additional_pools` expose désormais
  `k8s_version` par pool. Reste fonctionnel sans `os_image` (défaut plateforme).
- 4 runs `tftest` ajoutés (`os_image_passthrough`, `rejects_invalid_os_image`,
  `initial_pool_k8s_version_passthrough`, `additional_pool_k8s_version_passthrough`) ;
  16 runs au total, tous verts.

## [0.30.0]

Aligné sur le provider `cetic-group/ccp` **v5.0.0** (Windows sur VM/VMSS +
retrait de la ressource `ccp_windows_instance` legacy).

### Added — support Windows sur `compute/vm` et `compute/vm-scale-set`

- Nouvelle variable **`windows_license_consent`** (bool, défaut `false`) sur
  `compute/vm` et `compute/vm-scale-set` : reconnaître que CETIC Cloud ne fournit
  pas les licences Windows. Obligatoire (`true`) quand `template` est une image
  système Windows (`win-*`) ou un template custom capturé depuis une VM Windows
  (l'API renvoie 422 sinon). Ignoré pour Linux. Windows exige aussi un plan
  `medium`+ et un mot de passe administrateur fort (≥ 12 caractères, ≥ 3
  catégories).
- Nouvel **output `os_family`** (`linux` | `windows`) sur les deux modules.
- Nouvel **exemple `examples/windows-vm`** (VM Windows + VM scale set Windows, RDP).
- Tests `tftest` ajoutés sur `compute/vm` et `compute/vm-scale-set`.

### Changed

- **Cascade `versions.tf` → `>= 5.0.0`** sur les 41 modules / landing-zones /
  examples (plus aucun `>= 4.x`).

## [0.29.0] — 2026-06-13

Aligné sur le provider `cetic-group/ccp` **v4.9.0** (parité `ccp_bastion` ↔ `ccp_vpn_gateway`).

### Added — `managed/bastion` : nouveau module (bastion SSH standalone)

Le provider v4.9.0 enrichit la ressource `ccp_bastion` (parité avec
`ccp_vpn_gateway`) : `plan` (`small`/`medium`/`large`, défaut `small`, ForceNew),
`vpc_ids` (multi-VPC 1–5, Optional+Computed, le `vpc_id` primaire reste Required
et toujours inclus), `public_ip_id` (Optional+Computed) et `tags` + attribut
Computed `public_ip_address`. Aucun module n'enveloppait cette ressource
standalone (alors que `bastion_access` est câblé sur les 4 modules compute, et
qu'il existe `managed/vpn-gateway`).

Nouveau module **`modules/managed/bastion/`** calqué sur `managed/vpn-gateway` :

- **`variables.tf`** : `name` (1–100 chars, regex), `region` (`RNN`/`PAR`/`ABJ`),
  `plan` (défaut `small`), `vpc_ids` (liste) **ou** `vpc_id` (raccourci),
  `public_ip_id` (optionnel), `tags` (optionnel, ≤ 60 × ≤ 50 chars).
- **`main.tf`** : `ccp_bastion` avec normalisation VPC (`vpc_ids` prioritaire,
  VPC primaire dérivé, liste transmise uniquement en multi-VPC pour éviter un
  faux diff) + 2 `precondition` (≥ 1 et ≤ 5 VPC).
- **`outputs.tf`** : `id`, `status`, `endpoint_host`, `endpoint_port`,
  `public_ip_address`, `vpc_ids`.
- **`README.md`** : exemple, tableaux Inputs/Outputs, notes (immutabilité,
  provisioning asynchrone, ordre de destruction `depends_on = [module.vpc]`,
  distinction avec `bastion_access` des modules compute).
- **`tests/bastion.tftest.hcl`** : `mock_provider` + 5 runs nominaux
  (single-VPC, multi-VPC + plan + tags, public_ip, …) et 5 runs de rejet
  (region/plan/name/tags invalides, 0 VPC, > 5 VPC).

### Changed — cascade `versions.tf` → `>= 4.9.0`

Bump de **tous** les `versions.tf` (modules / landing-zones) à la contrainte
provider **`>= 4.9.0`** (40 fichiers : 35 depuis `>= 4.4.0`, 4 compute depuis
`>= 4.8.0`, 1 vpn-gateway depuis `>= 4.7.0`) — convention de cascade du CLAUDE.md.
Plus aucun plancher résiduel à 4.4.0 / 4.7.0 / 4.8.0.

## [0.28.0] — 2026-06-12 (rattrapage doc)

Aligné sur le provider `cetic-group/ccp` **v4.8.0** (#343 — stats accès/réseau,
`bastion_access` write-only sur instances / scale-sets / templates).

### Added — `compute/*` : argument `bastion_access`

Les 4 modules compute (`compute/container`, `compute/vm`,
`compute/container-scale-set`, `compute/vm-scale-set`) exposent l'argument
**`bastion_access`** (bool, défaut `false`), câblé sur la ressource sous-jacente.
Activé, il autorise le bastion du VPC à atteindre l'instance / les membres du
scale-set en SSH (accès write-only côté provider). Contrainte provider bumpée à
**`>= 4.8.0`** sur les `versions.tf` de ces 4 modules.

> Note : cette entrée documente après coup le travail livré en arbre sans entrée
> CHANGELOG (le journal s'arrêtait à 0.27.0).

## [0.27.0] — 2026-06-11

Aligné sur le provider `cetic-group/ccp` **v4.7.0** (support VPN site-à-site).

### Added — `managed/vpn-gateway` : peers site-à-site (`peer_type` + `site_cidrs`)

Le provider v4.7.0 ajoute à `ccp_vpn_peer` les attributs `peer_type`
(`client` | `site`, défaut `client`) et `site_cidrs` (sous-réseaux distants,
obligatoire pour un peer `site`). Le module les expose désormais :

- **`variables.tf`** : l'objet `peers` gagne `peer_type` (optional, défaut
  `client`) et `site_cidrs` (optional, défaut `[]`). Trois validations ajoutées :
  `peer_type ∈ {client, site}` ; un peer `site` exige au moins un `site_cidrs`
  tandis qu'un `client` doit le laisser vide ; chaque `site_cidrs` doit être un
  CIDR IPv4 valide.
- **`main.tf`** : `peer_type` et `site_cidrs` câblés sur chaque `ccp_vpn_peer`
  (`site_cidrs` envoyé uniquement pour les peers `site`).
- **`outputs.tf`** : l'output `peers` inclut `peer_type` et `site_cidrs`.
- **`README.md`** : documentation des deux types (client = appareil unique /
  nomade ; site = réseau distant en site-à-site) + exemple d'usage avec un peer
  `site`. Notes d'immutabilité (`peer_type`/`site_cidrs` forcent le remplacement).
- **`tests/`** : `mock_provider` aliasé `site` + 4 runs ajoutés (création peer
  `site`, rejet `site` sans `site_cidrs`, rejet `client` avec `site_cidrs`, rejet
  `peer_type` invalide) ; assertion `peer_type` défaut `client` sur le run multi.

Contrainte provider **`>= 4.7.0`** sur `versions.tf` du module (le champ
`site_cidrs` requiert le provider v4.7.0). Rétro-compatible : les peers existants
sans `peer_type` restent des `client`.

## [0.23.2] — 2026-06-02

### Fixed — plans AppGW : clés canoniques `appgw-*` (alias `small`/`medium`/`large`)

L'API valide les plans AppGW contre le catalogue `compute_plans` (kind=`appgw`),
dont les clés sont **`appgw-small` / `appgw-medium` / `appgw-large`**. Les modules
validaient uniquement les formes courtes → toute création échouait en 422.

- **`atomic/application-gateway`** : la variable `plan` accepte les clés canoniques
  `appgw-*` ET les alias courts (`small`/`medium`/`large`), normalisés vers la clé
  canonique avant l'appel API (même pattern que l'alias `vm_instance` → `vm` de
  `storage/block-volume` v0.18.1). Défaut : `appgw-small`. Test `accepts_canonical_plan_key`.
- **`managed/application-gateway`**, **`exposure/web-app-with-appgw`**,
  **`landing-zones/web-app-with-tls`**, **`landing-zones/basic-web-app`** :
  validations relâchées de la même façon (passthrough vers l'atomic qui normalise).
- Contrainte provider **`>= 4.1.1`** sur les 5 modules AppGW (le provider v4.1.1
  retire sa propre validation client-side en dur — les deux fixes vont ensemble).

Rétro-compatible : les consommateurs qui passaient `small`/`medium`/`large` obtiennent
désormais la clé canonique côté API (au lieu d'un 422).

## [0.23.1] — 2026-06-02

### Fixed — `landing-zones/vpc-design*` : refs de modules alignées

- Les landing-zones `vpc-design` / `vpc-design-peering` référençaient encore
  `?ref=v0.3.4` et l'ancienne adresse du provider. Refs alignées sur le repo courant. PR #28.

## [0.23.0] — 2026-06-02

Aligné sur le provider `cetic-group/ccp` **v4.1.0**. Cascade : contrainte
`>= 4.0.0` → **`>= 4.1.0`** sur tous les `versions.tf`, le README racine et les
exemples.

### Added — `network/public-ip` : `quantity` / `label` / `description`

- Nouvelles variables `quantity` (1-8, défaut 1), `label` (max 100 chars) et
  `description`. Quand `quantity > 1`, le `label` est automatiquement suffixé
  `-1`, `-2`, … La ressource passe en `count = var.quantity`.
- Outputs singuliers (`id`, `ip_address`, `status`, `attached_to_id`,
  `attached_to_type`) **rétro-compatibles** — pointent désormais sur la 1re IP
  (`ccp_public_ip.this[0]`). Ajout de `label` + `description` singuliers.
- Nouveaux outputs **liste** : `ids`, `ip_addresses`, `labels`.
- Tests `tests/public_ip.tftest.hcl` (quantité, suffixage du label, rejet
  `quantity = 9`).

### Changed — `exposure/load-balancer` : schéma listener aligné + ACME (BREAKING)

- La variable `listeners` est réécrite pour matcher le schéma réel
  `ccp_load_balancer.listener` du provider :
  * `protocol` accepte désormais `tcp` | `http` | **`https`**.
  * `frontend_port` → **`listen_port`**.
  * `algorithm` : `round_robin`/`least_conn`/`source_ip` → **`roundrobin`/`leastconn`/`source`**.
  * Ajout de `health_check_enabled`, `health_check_path`, `domain`,
    `acme_challenge` (`http01`/`dns01`), `acme_dns_provider`,
    `acme_dns_credentials` (sensible) — certificats Let's Encrypt automatiques.
  * Le `name` du listener est supprimé (la clé de map reste un label purement
    logique, non envoyé à l'API).
- Output `created_at` ajouté ; `status` documenté `provisioning`/`active`/`updating`/`error`.
- **Migration consumer** : renommer `frontend_port` → `listen_port`, et les
  valeurs d'`algorithm` (`round_robin` → `roundrobin`, etc.). Retirer tout
  `name` de listener.

### Changed — `atomic/appgw-listener` : ACME, retrait de `custom_domain` (BREAKING)

- La variable `custom_domain` (bool, no-op côté provider v4.1.0) est remplacée
  par `acme_challenge` (`http01`/`dns01`/`null`), `acme_dns_provider` et
  `acme_dns_credentials` (sensible) — câblés sur `ccp_appgw_listener`.
- Outputs : retrait de `custom_domain` ; ajout de `acme_challenge`,
  `acme_issued_at`, `acme_renew_after`.
- Les modules composites `exposure/web-app-with-appgw` et
  `managed/application-gateway` exposent désormais les mêmes champs ACME
  (`acme_challenge` défaut `http01`) à la place de `custom_domain`.
- Landing-zones : `basic-web-app` (`appgw_custom_domain` → `appgw_acme_challenge`
  + `appgw_acme_dns_provider`/`appgw_acme_dns_credentials`) et `web-app-with-tls`
  (`custom_domain = true` → `acme_challenge = "http01"`) mis à jour.
- **Migration consumer** : remplacer `custom_domain = true` par
  `acme_challenge = "dns01"` (+ `acme_dns_provider`/`acme_dns_credentials`) ou
  `acme_challenge = "http01"` selon le mode de validation souhaité.

## [0.22.0] — 2026-06-01

### Changed — provider renamed to `cetic-group/ccp` (local name `ccp`)

- The CETIC provider was renamed. Across the whole catalog (every
  `versions.tf`, `providers.tf`, example `main.tf`, README and docs):
  * Registry source `cetic-group/cetic-cloud-platform` → **`cetic-group/ccp`**.
  * Terraform local name `cetic-cloud-platform` → **`ccp`** (in
    `required_providers` declarations, `provider "…"` blocks and the
    `provider = …` attribute on every `resource "ccp_*"` / `data "ccp_*"`).
  * Provider version constraint bumped from `>= 3.2.0` to **`>= 4.0.0`**.
- Resource and datasource type names are **unchanged** — they keep the
  `ccp_*` prefix. Since the new local name (`ccp`) now matches that prefix,
  no `providers = { ... }` map is required on module calls (Terraform
  auto-resolves).

### Migration for consumers

```diff
 terraform {
   required_providers {
-    cetic-cloud-platform = {
-      source  = "cetic-group/cetic-cloud-platform"
-      version = ">= 3.2.0"
+    ccp = {
+      source  = "cetic-group/ccp"
+      version = ">= 4.3.0"
     }
   }
 }

-provider "cetic-cloud-platform" {}
+provider "ccp" {}

 module "vpc" {
   source = "github.com/cetic-group/cetic-cloud-terraform-modules//modules/network/vpc?ref=v0.22.0"
-  providers = { ccp = cetic-cloud-platform }
   ...
 }
```

## [0.18.0] — 2026-05-28

### Changed — bump provider constraint to `>= 2.0.0`

- Provider version constraint bumped from `>= 1.1.2` to `>= 2.0.0` across the
  catalog (every `versions.tf`, `providers.tf`, example `main.tf` and
  `README.md` snippet). Includes:
  * v1.1.3 — full ingress controller coverage on `ccp_k8s_cluster` doc + anti-leak cleanup
  * v1.1.4 — DB ×4 + LB missing params fix (`storage_gb`, `replicas`, `scale_set_id`, …)
  * v1.1.5 — sidebar category splits fix (Database/Databases, Network/Networking)
  * v1.2.0 — new `ccp_container_templates` + `ccp_vm_templates` datasources
  * v2.0.0 — **BREAKING**: removal of the deprecated `ccp_lxc_templates` +
    `ccp_qemu_templates` aliases

### Changed — docstring references to dropped datasources

- `landing-zones/{web-app-with-tls,basic-web-app}/variables.tf` —
  `description` strings pointing at `data.ccp_lxc_templates` updated to
  `data.ccp_container_templates` to match the v2 surface.

### Migration for consumers

If your root module pinned the provider to `~> 1.x`, you must bump to
`~> 2.0` and rename any `data "ccp_lxc_templates"` /
`data "ccp_qemu_templates"` to their v2 canonical names:

```diff
- data "ccp_lxc_templates" "available" {}
+ data "ccp_container_templates" "available" {}

- data "ccp_qemu_templates" "available" {}
+ data "ccp_vm_templates" "available" {}
```

Field access (`templates[*].key` / `display_name` / `is_default`) is
unchanged.

## [0.17.0] — 2026-05-28

### Changed — provider local name now `cetic-cloud-platform`

- Every `versions.tf` and `providers.tf` declares the provider with the
  canonical local name `cetic-cloud-platform` (matches the Terraform
  Registry's "Use Provider" snippet for `cetic-group/cetic-cloud-platform`).
  Resource type names continue with the fixed prefix `ccp_*`.
- All `resource "ccp_*"` / `data "ccp_*"` blocks inside modules,
  landing-zones and examples carry an explicit
  `provider = cetic-cloud-platform` attribute (required when the local
  name differs from the resource prefix).
- Provider version constraint bumped to `>= 1.1.2` across the catalog
  (includes the v1.0.0 cosmetic rename, v1.0.1 `attached_to_id` drift
  fix, v1.1.0 plan-time SNAT check + mutable `public_ip_id`, and the
  v1.1.2 hotfix for the k8s/db_credentials TypeName regression).
- Tests' `mock_provider "ccp"` renamed to `mock_provider "cetic-cloud-platform"`.

### Migration for consumers

The cleanest root-module pattern is now:

```hcl
terraform {
  required_providers {
    cetic-cloud-platform = {
      source  = "cetic-group/cetic-cloud-platform"
      version = "~> 1.1"
    }
  }
}

provider "cetic-cloud-platform" {}

module "vpc" {
  source = "github.com/cetic-group/cetic-cloud-terraform-modules//modules/network/vpc?ref=v0.17.0"
  # No `providers = { ... }` map needed — local names match.
  ...
}
```

Consumers still on `ccp` as their root local name can either switch (as
above) or pass `providers = { cetic-cloud-platform = ccp }` to each
module call.

## [0.15.0] — 2026-05-26

### Added — CCKS tier (HA control-plane exposure)

- **`modules/managed/k8s-cluster`** : nouvelle variable `tier`
  (string, défaut `"dev"`, validation `OneOf dev/prod`), propagée vers
  `ccp_k8s_cluster.tier` (provider ≥ 0.21.0). `dev` = frontal d'exposition
  unique (adapté dev/staging). `prod` = frontaux actif/passif + VIP
  flottante VNet pour la haute-disponibilité du plan de contrôle.
  Immuable (`ForceNew`).
- **`modules/managed/k8s-cluster`** : nouveaux outputs `tier`,
  `proxy_secondary_vmid`, `proxy_secondary_node`, `proxy_vip_vnet`
  (les trois derniers sont `null` en tier `dev`).
- **`landing-zones/k8s-platform`** : nouvelle variable passthrough
  `k8s_tier` (défaut `"dev"`) et output `cluster_tier`.
- Tests `terraform test` (4 cas) sur `managed/k8s-cluster` :
  défaut `dev`, acceptation `prod`, rejet d'un tier invalide, rejet d'une
  région invalide.

### Changed

- **Bump global provider** : tous les `versions.tf` / `providers.tf` /
  examples / README passent à `>= 0.21.0`. Couvre le nouvel attribut
  `ccp_k8s_cluster.tier` et les 3 outputs Computed associés.

### Notes

- Pas de breaking change : `tier` est Optional avec default `"dev"` côté
  provider et module (= comportement legacy). Compatible rétro pour tous
  les consommateurs existants.
- Changement de tier post-création = recréation du cluster
  (`ForceNew`). Choisir le tier à la création.

## [0.13.0] — 2026-05-21

### Added — AppGW route `strip_prefix`

- **`modules/atomic/appgw-route`** : nouvelle variable `strip_prefix`
  (bool, défaut `false`), propagée vers `ccp_appgw_route.strip_prefix`
  (provider ≥ 0.19.0). Quand `true` et `path_match` non vide en mode
  `prefix`/`exact`, la gateway retire le préfixe de l'URL avant forward
  au backend (ex. `/web-app/foo` → `/foo`).
- **`modules/managed/application-gateway`** et
  **`modules/exposure/web-app-with-appgw`** : ajout de `strip_prefix`
  (bool, défaut `false`) au schéma `routes[*]`, passthrough vers le
  sous-module `atomic/appgw-route`.

### Changed

- **Bump global provider** : tous les `versions.tf` / `providers.tf` /
  examples / README passent de `>= 0.18.0` à `>= 0.19.0`. Couvre le
  nouvel attribut `ccp_appgw_route.strip_prefix`.

### Notes

- Pas de breaking change : `strip_prefix` est Optional avec default
  `false` (= comportement legacy). Compatible rétro pour tous les
  consommateurs existants.

## [0.12.0] — 2026-05-20

### Added — Load Balancer plan tiers

- **`modules/exposure/load-balancer`** : nouvelle variable `plan`
  (string, défaut `"small"`, validation `OneOf small/medium/large`),
  propagée vers le resource provider `ccp_load_balancer.plan`
  (provider ≥ 0.18.0). Compatible rétro : sans bump explicite côté
  consommateur, le LB conserve le tier `small` par défaut.
- **`landing-zones/basic-web-app`** : nouvelle variable `lb_plan`
  (string, défaut `"small"`) exposée en surface pour piloter la
  capacité du LB quand `exposure_type = "lb"`. README mis à jour.

### Changed

- **Bump global provider** : tous les `versions.tf` / providers.tf /
  examples / README (41 fichiers au total) passent de `>= 0.16.0` ou
  `>= 0.17.0` à `>= 0.18.0`. Couvre le nouvel attribut
  `ccp_load_balancer.plan` ainsi que les ajouts cumulés de la v0.17.0
  (support plans).

### Notes

- `plan` côté provider est `Optional+Computed+Default("small")` avec
  `RequiresReplace()` — un consommateur qui passe de `small` à `medium`
  via `terraform apply` verra un destroy+create de la ressource. Aucun
  redimensionnement en place de la paire LB (limitation plateforme).

## [Unreleased] — Billing v2

### Added

- **`modules/managed/billing-budget`** — module composé qui combine
  `ccp_budget` + optionnel `ccp_commit`. Cap mensuel en euros (converti
  en cents), alertes 50/80/100% configurables, hard-stop à 100%, et
  engagement `monthly` (-10%) / `yearly` (-20%) activable en une variable.
  Compatible provider ≥ 0.16.0.

### Changed

- **Bump global provider** : tous les `versions.tf` passent à `>= 0.16.0`
  (auparavant `>= 0.14.0` / `>= 0.15.0`). Couvre les nouvelles resources
  / datasources billing v2 : `ccp_pricing`, `ccp_promo_codes_available`,
  `ccp_budget`, `ccp_commit`.

## [Unreleased précédent] — Application Gateway v1 complétion

### Added

- **`modules/atomic/appgw-listener`** — nouveau module 1-1 sur
  `ccp_appgw_listener` (provider ≥ 0.14.0). Permet de déclarer 1 hostname +
  1 cert Let's Encrypt indépendamment de l'AppGW parente.
  Outputs riches : `acme_status`, `acme_last_renewal_at`, `cert_path`.
- **`modules/atomic/appgw-target-group-member`** — nouveau module 1-1 sur
  `ccp_appgw_target_group_member`. Utile pour ajouter dynamiquement un
  backend dans un target group ou piloter `enabled=false` (drain) sur un
  member précis sans toucher au reste du pool.
- **`modules/managed/application-gateway`** — nouveau composable haut-niveau
  qui orchestre AppGW + listeners + target groups + routes en un seul
  `module` block. S'appuie sur les 4 modules `atomic/appgw-*` (gateway,
  listener, target-group, route). Pendant L7 de `managed/registry` et
  `managed/database`.
- **`landing-zones/web-app-with-tls`** — nouvelle landing zone single-tenant
  pour exposer 1 container backend sur 1 domaine client (HTTPS auto via
  ACME DNS-01) avec WAF et basic auth optionnels. Vise le cas simple
  (admin panel, dashboard) — pour multi-instance / multi-route, utiliser
  directement `managed/application-gateway`.

### Changed

- **`modules/atomic/appgw-route`** — breaking change interne (input renommé).
  - **Supprimé** : variable `basic_auth_secret_ref` (qui ne correspondait à
    aucun input réel du provider — `basic_auth_secret_ref` est uniquement
    Computed côté `ccp_appgw_route`).
  - **Ajouté** : variable `basic_auth_users = list(object({user, password}))`
    `sensitive = true`, propagée vers le nested block `basic_auth_user` du
    provider via `dynamic`. Les mots de passe sont persistés en clair dans
    le state Terraform (cf. README) et hashés server-side dans une entrée
    Secret Manager.
  - **Ajouté** : output `basic_auth_secret_ref` (référence opaque retournée
    par le provider, `sensitive = false` car non exploitable seule).
  - Tests mis à jour : nouveau cas `creates_route_with_basic_auth`, nouveau
    cas `rejects_empty_user_in_basic_auth`.
- **`modules/exposure/web-app-with-appgw`** — propage le rename
  `basic_auth_secret_ref` → `basic_auth_users` dans le schéma
  `routes[*].policies`. README mis à jour avec un exemple basic auth.

### Notes

- Aucun bump de version provider requis : tout repose sur le provider
  `>= 0.14.0` déjà supporté. La feature `basic_auth_user` (nested block)
  existe depuis la release Application Gateway v1 (provider v0.14.0).
- **Migration** des consumers qui utilisaient `basic_auth_secret_ref`
  côté module : remplacer par `basic_auth_users` et déplacer le contenu du
  Secret Manager hors-bande vers des variables Terraform (`var.alice_password`).
  L'ancien attribut ne fonctionnait de toute façon pas (provider ne le
  prenait pas en input — c'était un no-op silencieux).
- Tag SemVer recommandé : **`v0.8.0`** quand prêt à release — minor bump
  par rapport à `v0.7.x` (nouveaux modules, breaking change interne sur un
  module récent dont aucun consumer prod ne dépend encore).

---

## [0.7.0] — 2026-05-13

### Added

- `modules/atomic/secret` — Secret Manager v1 (provider ≥ 0.13.0).

## [0.6.0] — 2026-05-13

### Changed (breaking)

- `compute/*` : `root_password` désormais obligatoire (provider ≥ 0.12.0).

## [0.5.0] — 2026-05-12

### Added

- `modules/managed/iam-role` + 3 atomic IAM (`iam-role`, `iam-role-assignment`,
  `service-account`) — IAM Roles v1 (provider ≥ 0.11.0).
- `landing-zones/iam-team-segregation`.

## [0.4.0] — 2026-05-10

### Added

- `modules/managed/registry` — CETIC Container Registry (CCR) (provider ≥ 0.10.0).
