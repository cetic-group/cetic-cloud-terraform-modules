# cetic-cloud-terraform-modules

Modules Terraform officiels pour orchestrer **[CETIC Cloud Platform](https://cloud.cetic-group.com)** — du module atomique 1-1 avec le provider jusqu'aux landing zones complètes prêtes à l'emploi.

[![License: Apache 2.0](https://img.shields.io/badge/License-Apache%202.0-blue.svg)](LICENSE)
[![Terraform >= 1.7](https://img.shields.io/badge/Terraform-%E2%89%A5%201.7-purple.svg)](https://www.terraform.io)
[![Provider](https://img.shields.io/badge/provider-cetic--group%2Fccp-orange.svg)](https://registry.terraform.io/providers/cetic-group/ccp/latest)

> **Repo officiel** : https://github.com/cetic-group/cetic-cloud-terraform-modules
> **Support** : ouvrez une issue ou contactez-nous sur https://console.cloud.cetic-group.com

---

## Architecture (landing zone)

```
.
├── modules/                  # Modules réutilisables, faible couplage
│   ├── atomic/               # 1-1 avec le provider — primitives
│   │   ├── ssh-key/
│   │   ├── api-key/
│   │   ├── org-member/
│   │   ├── custom-template/
│   │   ├── iam-role/
│   │   ├── iam-role-assignment/
│   │   ├── service-account/
│   │   └── secret/
│   ├── network/              # VPC, peering, IP publique, DNS privé
│   │   ├── vpc/              # VPC + VNets + IP reservations + firewall rules
│   │   ├── vpc-peering/
│   │   ├── dns-zone/         # Zone DNS répondue dans le réseau privé + records
│   │   └── public-ip/
│   ├── compute/              # Containers, VMs, scale sets
│   │   ├── container/
│   │   ├── container-scale-set/
│   │   ├── vm/
│   │   └── vm-scale-set/
│   ├── storage/              # Block + object storage
│   │   ├── block-volume/
│   │   └── bucket/
│   ├── exposure/             # Load balancing
│   │   └── load-balancer/    # Multi-listener, backends explicites ou par tag
│   └── managed/              # Services managés CETIC Cloud
│       ├── database/         # Sous-modules pg / valkey / mysql / ferretdb
│       ├── k8s-cluster/      # CCKS + node pools + ingress
│       ├── registry/         # CETIC Container Registry (CCR)
│       └── iam-role/         # IAM role custom (Roles v1) avec composition statements/conditions
│
├── landing-zones/            # Compositions prêtes à l'emploi
│   ├── basic-web-app/        # VPC + LB + scale set + DB PG (3-tier)
│   ├── k8s-platform/         # VPC + CCKS + ingress + DB
│   ├── iam-team-segregation/ # Roles + SAs ségrégués dev/staging/prod (Roles v1)
│   └── multi-region-ha/      # 3 régions + LB cross-region
│
├── examples/                 # Recettes d'utilisation simples
│   ├── quickstart-container/
│   ├── web-3tier/
│   └── k8s-with-database/
│
└── tests/                    # Tests `terraform test` natifs (HCL)
```

## Quick start

```hcl
terraform {
  required_version = ">= 1.7"
  required_providers {
    ccp = {
      source  = "cetic-group/ccp"
      version = ">= 7.6.0"
    }
  }
}

provider "ccp" {
  api_url = "https://api.cloud.cetic-group.com"
  api_key = var.ccp_api_key  # `ccp_live_…`
}

module "vpc" {
  source = "github.com/cetic-group/cetic-cloud-terraform-modules//modules/network/vpc?ref=v0.22.0"

  name   = "production"
  region = "RNN"

  vnets = {
    web  = { cidr = "10.0.1.0/24", snat = true, tags = ["web"] }
    data = { cidr = "10.0.2.0/24", snat = true, tags = ["data"] }
  }
}
```

> **Local name = `ccp`.** Modules' `versions.tf` files declare the provider
> under the local name `ccp` (matching the `ccp_*` resource prefix), so no
> `providers = {...}` map is needed on module calls — Terraform auto-resolves.

Ou plus simple : `landing-zones/basic-web-app` qui compose tout :

```hcl
module "web_app" {
  source = "github.com/cetic-group/cetic-cloud-terraform-modules//landing-zones/basic-web-app?ref=v0.8.0"

  org_prefix        = "acme"
  region            = "RNN"
  ssh_public_key    = file("~/.ssh/id_ed25519.pub")
  app_root_password = var.app_root_password
  app_replicas      = 3
}

output "url" {
  value = module.web_app.public_url
}
```

### IAM Roles v1 (depuis v0.5.0)

```hcl
# Crée un rôle custom + un service account CI + l'assignment
module "registry_deployer" {
  source = "github.com/cetic-group/cetic-cloud-terraform-modules//modules/managed/iam-role?ref=v0.8.0"

  name        = "RegistryDeployer-prod"
  description = "Push autorisé sur registry/prod-* uniquement"
  statements = [
    {
      effect    = "Allow"
      actions   = ["registry:Push", "registry:Pull"]
      resources = ["arn:ccp:registry:rnn:${var.tenant_id}:registry/prod-*"]
    },
  ]
}

module "ci_prod" {
  source = "github.com/cetic-group/cetic-cloud-terraform-modules//modules/atomic/service-account?ref=v0.8.0"

  name       = "ci-prod"
  expires_at = "2027-05-12T00:00:00Z"
}

module "ci_prod_can_deploy" {
  source = "github.com/cetic-group/cetic-cloud-terraform-modules//modules/atomic/iam-role-assignment?ref=v0.8.0"

  role_id        = module.registry_deployer.role_id
  principal_type = "service_account"
  principal_id   = module.ci_prod.id
}

output "ci_prod_token" {
  value     = module.ci_prod.token   # ccp_sa_*** — affiché une seule fois
  sensitive = true
}
```

Ou utilise la landing-zone **`iam-team-segregation`** qui compose ce pattern × 3 environnements (dev / staging / prod) + un rôle transverse `BillingViewer`.

## Versionnage

Suit le provider `cetic-group/ccp`. Tag SemVer :
- `v0.1.x` : compatible provider `>= 0.5.0`
- `v0.4.x` : compatible provider `>= 0.10.0`
- `v0.5.x` : compatible provider `>= 0.11.0` — ajoute les modules IAM (Roles v1) + landing-zone `iam-team-segregation`
- `v0.6.x` : compatible provider `>= 0.12.0` — `root_password` désormais obligatoire sur `compute/vm`, `compute/container`, `compute/vm-scale-set`, `compute/container-scale-set` (breaking)
- `v0.7.x` : compatible provider `>= 0.13.0` — ajoute `atomic/secret` (Secret Manager v1) avec rotation server-side + projection K8s via CRD `CCPSecret`
- `v0.8.x` : compatible provider `>= 0.14.0` — ajoute les modules Application Gateway v1 (`atomic/application-gateway`, `atomic/appgw-route`, `atomic/appgw-target-group`, `exposure/web-app-with-appgw`) et l'option `exposure_type = "appgw"` dans la landing-zone `basic-web-app`
- `v0.15.x` : compatible provider `>= 0.21.0` — ajoute la variable `tier` (`dev`/`prod`) à `managed/k8s-cluster` (frontal d'exposition HA actif/passif + VIP flottante en `prod`) et le passthrough `k8s_tier` dans la landing-zone `k8s-platform`
- `v0.16.x` : compatible provider `>= 0.23.0` — passthrough `taints` sur `managed/k8s-cluster` et la landing-zone `k8s-platform` (champ `taints` dans chaque pool de `additional_pools`)
- `v0.22.x` : compatible provider `>= 4.0.0` — renommage du provider : adresse Registry `cetic-group/ccp`, nom local Terraform `ccp` (les ressources restent `ccp_*`)
- `v0.23.x` : compatible provider `>= 4.1.0` — `network/public-ip` (`quantity`/`label`/`description` + outputs liste), `exposure/load-balancer` aligné sur le schéma listener réel du provider (`listen_port`/`roundrobin`/… + Let's Encrypt ACME), `atomic/appgw-listener` migre `custom_domain` → `acme_challenge`/`acme_dns_provider`/`acme_dns_credentials`
- `v0.28.x` : compatible provider `>= 4.8.0` — variable `bastion_access` (bool) sur les 4 modules `compute/*` (opt-in accès SSH via le Bastion, #343/#307)
- `v0.35.x` : compatible provider `>= 6.3.0` — nouveau module `network/dns-zone` (zone DNS privée + enregistrements ; sortie `resolver_by_vnet` = sous-réseau → adresse du serveur de noms à y utiliser) et plancher provider homogène sur les 50 déclarations du dépôt
- `v0.36.x` : compatible provider `>= 7.0.0` — retrait du module `atomic/ipaas-pool` et des outputs liés aux attributs retirés du provider v7
- `v0.38.x` : compatible provider `>= 7.3.2` (Terraform `>= 1.9` pour les modules AppGW) — cache AppGW par plan, `replica_count` AppGW/LB, politiques d'accès AppGW typées, CORS bucket, IP de sortie dédiée VPC
- `v0.39.x` : compatible provider `>= 7.5.0` — versionnage bucket (`storage/bucket`, variable `versioning`), output `egress_ip_type` de `network/vpc` déprécié (toujours `null`)
- `v0.40.x` : compatible provider `>= 7.6.0` — plans CCKS (`plan` = `starter`/`standard`/`pro`, `tier` déprécié), `maintenance`, `oidc`, `timeouts` et outputs `plan`/`etcd_volume_gb`/`node_ip_block_size`/`current_k8s_version` sur `managed/k8s-cluster` et la landing-zone `k8s-platform`
- `v0.41.x` : compatible provider `>= 7.6.0` — `k8s_version` requis au format `X.Y.Z` sur `managed/k8s-cluster` et la landing-zone `k8s-platform` (breaking), `os_template_key` dérivée de la version par défaut et lue à la création seulement, versions de pool validées (« v » initial toléré)
- bump majeur (`v1.0.0`) quand le provider stabilise son API

## Tests

```bash
make fmt          # terraform fmt -recursive
make validate     # terraform init + validate sur tous les modules
make lint         # tflint sur tous les modules
make test         # terraform test natif (plan-only, pas d'apply)
```

## Contributions

PRs bienvenues. Conventions :
- 1 module = 1 dossier avec `main.tf`, `variables.tf`, `outputs.tf`, `versions.tf`, `README.md`, optionnellement `tests/`
- Variables typées strictement (`object({ … })`, pas de `any`)
- Outputs riches (au moins l'`id`, plus tout attribut utile cross-module)
- README généré par `terraform-docs` (Makefile target `make docs`)

## Licence

Apache 2.0 — voir [LICENSE](LICENSE).

## Cache HTTP des Application Gateways

Les modules `atomic/application-gateway`, `managed/application-gateway` et
`exposure/web-app-with-appgw` exposent `cache_enabled`. Le plan détermine
`cache_size_mb` et `cache_max_object_kb`, disponibles uniquement en outputs.
Les politiques des routes sont exposées par `atomic/appgw-route` et les
modules composés. Changer de plan ajuste automatiquement les dimensions.

Cette évolution nécessite le provider **7.3.2+** et l'API correspondante.
Retirez les anciennes dimensions explicites des configurations expérimentales,
mettez à jour les contraintes, puis lancez `terraform init -upgrade` et
`terraform plan`. Conservez les ressources existantes dans l'état.
Les providers 7.3.1 et antérieurs peuvent signaler un résultat incohérent avec la nouvelle API :
coordonnez la mise à jour des clients avant son déploiement.

> **EN:** Cache dimensions are plan-managed outputs. Upgrade to provider 7.3.2+
> and remove legacy size inputs before using the updated API.
