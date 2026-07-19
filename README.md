# 💙 Cisco ACI **L3 Interface Policy** Terraform Module

> Manage a Cisco ACI **L3 Interface Policy** — a fabric policy (class `l3IfPol`, DN `uni/fabric/l3IfP-{name}`) controlling BFD for the fabric's IS-IS underlay on Layer 3 fabric links — as a typed, secure-by-default building block targeting `CiscoDevNet/aci ~> 2.20`.

![Terraform](https://img.shields.io/badge/Terraform-%3E%3D1.3.0-7B42BC?logo=terraform&logoColor=white)
![Provider](https://img.shields.io/badge/CiscoDevNet%2Faci-~%3E%202.20-00BCEB?logo=cisco&logoColor=white)
![Module Version](https://img.shields.io/badge/module-v1.0.0-1F6FEB)
![Type](https://img.shields.io/badge/type-standalone-8957E5)
![Resources](https://img.shields.io/badge/resources-1-2E7D32)

## 🧩 Overview

This module manages a single ACI L3 Interface Policy and its metadata tail as one coherent, secure-by-default unit:

- 🧵 **The L3 Interface Policy** (`aci_l3_interface_policy.this`) — a fabric policy in the ACI Management Information Tree (MIT), addressed by the Distinguished Name `uni/fabric/l3IfP-{name}`, and referenced by fabric interface (port) policy group constructs to control per-link BFD-for-IS-IS behavior.
- 📡 **BFD for IS-IS** (`bfd_isis`) — enables or disables Bidirectional Forwarding Detection for the IS-IS protocol that forms the ACI fabric's own underlay routing between leaf and spine switches; disabled by default.
- 🏷️ **The metadata tail this resource actually exposes** — `annotation` (preserved as `orchestrator:terraform` so Terraform-managed objects are identifiable in APIC), `name_alias`, and `description`. This resource's live schema does not carry `owner_key`, `owner_tag`, `annotations`, or `tags` — nothing is invented to fill that gap.
- 🔑 **Scope, not credentials** — the policy is a fixed-root fabric object with no parent DN; authentication and the APIC URL are the caller's provider concern and are never module variables.

> 💡 **Why it matters:** BFD for IS-IS shortens failure-detection time on the fabric's own leaf-spine backbone links, tightening fabric convergence when a link fails. It is a fabric-wide, not tenant-scoped, decision — every fabric port that ends up referencing this policy inherits whatever posture it holds, so keeping it off until a design calls for faster convergence, and identifiable when it is turned on, matters more here than on a per-tenant object.

## ❤️ Support this project

If these Terraform modules have been helpful to you or your organization, I'd appreciate your support
in any of the following ways:

- ⭐ **Star this repository** to help others discover this Terraform module.
- 🤝 **Connect with me on LinkedIn:** [linkedin.com/in/microsoftexpert](https://www.linkedin.com/in/microsoftexpert)
- ☕ **Buy me a coffee:** [buymeacoffee.com/microsoftexpert](https://buymeacoffee.com/microsoftexpert)

Whether it's a star, a professional connection, or a coffee, every gesture helps keep these modules
actively maintained and continually improving. Thank you for being part of the community!

## 🗺️ Where this fits in the family

```mermaid
graph LR
  apic["Cisco APIC fabric (provider auth, out of band)"]:::ext
  l3ifp["terraform-aci-l3-interface-policy (this module)"]:::this
  cls["aci_l3_interface_policy - class l3IfPol - DN uni/fabric/l3IfP-{name}"]:::keystone
  fpg["fabric interface (port) policy groups - Fabric Policies tree"]:::ext

  apic -->|"provider configured by caller"| l3ifp
  l3ifp -->|"manages"| cls
  cls -->|"referenced by name for BFD-ISIS on fabric links"| fpg

  classDef this fill:#00BCEB,color:#fff,stroke:#00BCEB;
  classDef keystone fill:#0D274D,color:#fff,stroke:#0D274D;
  classDef ext fill:#eeeeff,color:#333,stroke:#9999ff;
```

The L3 Interface Policy is a fixed-root fabric object under `uni/fabric`. It takes no parent DN and emits an `id` (its DN, `uni/fabric/l3IfP-{name}`) that fabric interface (port) policy group constructs — the Fabric Policies tree objects that bind interface-level policies to specific leaf-to-spine and spine-to-spine fabric links — consume by name. This module suite's current catalog does not yet include a dedicated sibling module for that consuming side, so it is shown here as external context rather than a named sibling module — this diagram stays honest about what is, and is not, modeled today.

## 🧬 What this module builds

```mermaid
graph TD
  n["l3_interface_policy.name (required, immutable)"]:::in
  bfd["bfd_isis (BFD for the fabric IS-IS underlay)"]:::in
  meta["annotation / name_alias / description"]:::in
  this["aci_l3_interface_policy.this (keystone, l3IfPol)"]:::this
  oid["output: id (DN uni/fabric/l3IfP-{name})"]:::out
  onm["output: name"]:::out

  n --> this
  bfd --> this
  meta --> this
  this --> oid
  this --> onm

  classDef this fill:#00BCEB,color:#fff,stroke:#00BCEB;
  classDef in fill:#f5f5f5,color:#333,stroke:#cccccc;
  classDef out fill:#eeeeff,color:#333,stroke:#9999ff;
```

**Resource inventory**

| Resource | Name | Cardinality | Role |
|---|---|---|---|
| `aci_l3_interface_policy` | `this` | 1 (keystone) | The L3 Interface Policy / fabric IS-IS BFD toggle (`l3IfPol`). |

## ✅ Provider / Versions

| Requirement | Value |
|---|---|
| Terraform | `>= 1.3.0` (uses `optional()` object defaults) |
| Provider | `CiscoDevNet/aci ~> 2.20` |
| Provider block | **None in this module** — the caller configures and authenticates the provider (username/password, X.509 signature, or login domain) out of band. |
| Scope | None — the policy is a fixed-root fabric object under `uni/fabric` (no parent DN). |

**Schema notes that bite** (verified against the live provider schema):

- 🔒 **`l3_interface_policy.name` is immutable.** It composes the DN (`uni/fabric/l3IfP-{name}`), so changing it forces replacement — a new policy DN, and any fabric port policy group still pointing at the old DN loses its relation. Treat renames as migrations.
- ℹ️ **`aci_l3_interface_policy` is a classic (SDKv2) resource.** Confirmed against the live provider's own validator: an invalid `bfd_isis` value is rejected with `expected bfd_isis to be one of ["disabled" "enabled"], got ...` — the classic SDKv2 error shape, not the plugin-framework's `Attribute ... value must be one of` phrasing. It carries no `relation_to_*` typed attributes and no protocol-v6 migration banner.
- ⚠️ **No `owner_key`, `owner_tag`, `annotations`, or `tags` on this resource.** Confirmed against both the live provider schema (`terraform providers schema -json`) and the provider documentation — the schema stops at `name`, `bfd_isis`, `annotation`, `name_alias`, `description`, `id`. Unlike most modules in this suite, this module's metadata tail is intentionally the bare trio; nothing was invented to compensate.
- ℹ️ **No `parent_dn` / `tenant_dn` attribute at all.** Unlike tenant-scoped modules, this policy's DN is fixed directly under `uni/fabric`, computed by APIC from `name` alone — there is nothing to wire as a parent.
- ℹ️ **Confirmed enum values** (via the live provider's own validator, not the doc snapshot alone): `bfd_isis` — `disabled`, `enabled` (default `disabled`).
- ℹ️ **`id` is the DN** (`uni/fabric/l3IfP-{name}`), computed by APIC at create. It is the value a fabric port policy group construct would consume through its own L3 Interface Policy relation.
- ⚠️ **`annotation` (singular) is the only orchestrator marker here.** There is no separate `annotations` (plural) tagAnnotation list on this resource, unlike most other modules in this suite.

## 🔑 Required APIC Roles & Privileges

Scope the caller's APIC login to the least privilege this module needs:

- **Create / delete an L3 Interface Policy:** the `admin` role, or a custom role with fabric-policy write privilege (the `fabric-admin` scope) — Fabric Policies are shared fabric infrastructure, not tenant-scoped, and are typically not delegable to a narrower tenant security domain.
- **Day-2 management:** can be delegated to a custom role scoped to fabric-policy write privilege without full fabric-admin rights, where the APIC's RBAC configuration supports that narrower delegation.
- **Referencing fabric interface policy groups:** **read** on this policy so a fabric port policy group's L3 Interface Policy relation can resolve it.

The module never sees a credential — authentication is a provider/caller concern supplied out of band (e.g. `ACI_USERNAME` / `ACI_PASSWORD`, or `ACI_PRIVATE_KEY` / `ACI_CERT_NAME` for signature-based auth).

## Cisco ACI Prerequisites

- A reachable Cisco APIC (`ACI_URL`) whose version is compatible with the `~> 2.20` provider, with the provider configured and authenticated by the caller.
- In production, the provider should be configured with `insecure = false` and proper CA trust — the provider's own default (`insecure = true`, skip TLS verification) is not a safe steady state.
- No parent object is required — `uni/fabric` always exists on a running APIC.
- Any fabric interface (port) policy group that will reference this policy is owned by its own construct and created independently — this module does not manage that side of the relation.

## 📁 Module Structure

```
terraform-aci-l3-interface-policy/
├── providers.tf     # terraform{} + required_providers (aci ~> 2.20); no provider block
├── variables.tf     # the l3_interface_policy object — deeply typed, secure defaults, heredoc schema, validations
├── main.tf          # aci_l3_interface_policy.this (keystone) + BFD-ISIS posture + metadata tail
├── outputs.tf       # id (the DN) first, then name
├── README.md        # this document
├── SCOPE.md         # cross-module contract (scope, consumes/emits, roles, prerequisites)
├── LICENSE          # MIT
└── .gitignore       # canonical library ignore set
```

## ⚙️ Quick Start

```hcl
# The caller configures the provider (authentication is out of band).
provider "aci" {
  # username / password, or private_key + cert_name for signature auth;
  # url = "https://apic.example.com"; set insecure = false in production.
}

module "l3_interface_policy" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-l3-interface-policy.git?ref=v1.0.0"

  l3_interface_policy = {
    name = "default-l3-fabric"
  }
}

output "l3_interface_policy_dn" {
  value = module.l3_interface_policy.id # wire into a fabric port policy group's L3 Interface Policy relation
}
```

## 🔌 Cross-Module Contract

**Consumes**

| Input | Type | Typical source |
|---|---|---|
| `l3_interface_policy` | `object({...})` | caller (name + BFD-ISIS posture + metadata tail) |

**Emits**

| Output | Description | Consumed by |
|---|---|---|
| `id` | L3 Interface Policy DN (`uni/fabric/l3IfP-{name}`) — primary reference | fabric interface (port) policy group constructs (their L3 Interface Policy relation) |
| `name` | Policy name | composition / audit |

## 📚 Example Library

<details><summary><strong>1 · Minimal — a policy with secure defaults</strong></summary>

```hcl
module "l3_interface_policy" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-l3-interface-policy.git?ref=v1.0.0"

  l3_interface_policy = {
    name = "default-l3-fabric"
  }
}
```

> 💡 The minimal call creates the policy with BFD for IS-IS disabled — the provider's own conservative default. `annotation` is preserved as `orchestrator:terraform`, so the object is identifiable as Terraform-managed in APIC.
</details>

<details><summary><strong>2 · Enabling BFD for IS-IS — faster fabric convergence</strong></summary>

```hcl
module "l3_interface_policy" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-l3-interface-policy.git?ref=v1.0.0"

  l3_interface_policy = {
    name     = "fast-convergence"
    bfd_isis = "enabled"
  }
}
```

> ⚠️ Enabling BFD for IS-IS is a fabric-wide convergence-tuning decision, not a per-tenant one. Confirm the fabric's platform support and operational runbooks before enabling it broadly.
</details>

<details><summary><strong>3 · Documenting the policy's purpose (name_alias + description)</strong></summary>

```hcl
module "l3_interface_policy" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-l3-interface-policy.git?ref=v1.0.0"

  l3_interface_policy = {
    name        = "fast-convergence"
    bfd_isis    = "enabled"
    name_alias  = "Fabric Fast Convergence"
    description = "Enables BFD for IS-IS on fabric backbone links for faster failure detection."
  }
}
```

> ℹ️ `name_alias` is a display alias shown in the APIC GUI; `name` remains the immutable identity encoded in the DN. `description` is free-form and does not affect forwarding behavior.
</details>

<details><summary><strong>4 · A custom annotation marker</strong></summary>

```hcl
module "l3_interface_policy" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-l3-interface-policy.git?ref=v1.0.0"

  l3_interface_policy = {
    name       = "default-l3-fabric"
    annotation = "orchestrator:terraform:network-platform"
  }
}
```

> 🔒 Keep the `orchestrator:terraform` prefix so Terraform-managed objects stay identifiable in APIC. This suite defaults `annotation` to `orchestrator:terraform`; override it only to extend, not to erase, that marker.
</details>

<details><summary><strong>5 · Coexisting with the fabric's factory-default L3 Interface Policy</strong></summary>

```hcl
module "l3_interface_policy_lab" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-l3-interface-policy.git?ref=v1.0.0"

  l3_interface_policy = {
    name        = "lab-fast-convergence"
    bfd_isis    = "enabled"
    description = "Additional named policy for the lab POD; does not alter the fabric's built-in default."
  }
}
```

> ℹ️ APIC ships a built-in `default` L3 Interface Policy under `uni/fabric` on every fabric. This module creates **additional**, independently-named policies alongside it — it does not manage or require importing that built-in default.
</details>

<details><summary><strong>6 · Staged validation in a lab POD before fabric-wide rollout</strong></summary>

```hcl
module "l3_interface_policy_lab_validation" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-l3-interface-policy.git?ref=v1.0.0"

  l3_interface_policy = {
    name        = "pod9-lab-bfd-isis"
    bfd_isis    = "enabled"
    name_alias  = "POD9 Lab BFD Validation"
    description = "Validates BFD-for-ISIS convergence behavior in the lab POD prior to production adoption."
  }
}
```

> 💡 Because this is a fabric-wide protocol behavior, validating it in an isolated lab POD first — before wiring the policy into any production fabric interface policy group — is a reasonable rollout discipline for a change of this scope.
</details>

<details><summary><strong>7 · Reverting an enabled policy back to the safe default</strong></summary>

```hcl
module "l3_interface_policy" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-l3-interface-policy.git?ref=v1.0.0"

  l3_interface_policy = {
    name        = "fast-convergence"
    bfd_isis    = "disabled" # explicit rollback from a previously enabled state
    description = "Rolled back pending further validation — see change record."
  }
}
```

> ℹ️ Because the empty/minimal call already yields `bfd_isis = "disabled"`, an explicit rollback only needs to set the field back (or remove the override entirely) — there is no separate "reset" action.
</details>

<details><summary><strong>8 · Change-controlled enablement (description records a change ticket)</strong></summary>

```hcl
module "l3_interface_policy" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-l3-interface-policy.git?ref=v1.0.0"

  l3_interface_policy = {
    name        = "fast-convergence"
    bfd_isis    = "enabled"
    description = "Enabled per CHG0012345 — fabric convergence tuning, approved by network platform."
  }
}
```

> 🔒 This module accepts no dedicated change-ticket field — `description` is the only free-form field available, so recording the approving change record there keeps the fabric-wide toggle auditable in APIC itself. Route the underlying approval through your organization's own change-management process; this module only carries the resulting configuration.
</details>

<details><summary><strong>9 · A fully-specified policy (all fields combined)</strong></summary>

```hcl
module "l3_interface_policy" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-l3-interface-policy.git?ref=v1.0.0"

  l3_interface_policy = {
    name        = "fast-convergence"
    bfd_isis    = "enabled"
    name_alias  = "Fabric Fast Convergence"
    description = "Enables BFD for IS-IS on fabric backbone links; CHG0012345."
    annotation  = "orchestrator:terraform:network-platform"
  }
}
```

</details>

<details><summary><strong>10 · Least-privilege operating model (documentation variant)</strong></summary>

```hcl
# Configure the provider with a login scoped to fabric-policy management —
# not a fabric-wide admin — for day-2 changes to an existing policy.
provider "aci" {
  # username    = "svc-fabric-admin"   # a fabric-admin-equivalent role,
  #                                     # write-scoped to Fabric Policies
  # private_key = var.apic_private_key  # signature auth avoids login-rate limits
  # cert_name   = "terraform-cert"
  # url         = "https://apic.example.com"
  # insecure    = false
}

module "l3_interface_policy" {
  source              = "git::https://github.com/microsoftexpert/terraform-aci-l3-interface-policy.git?ref=v1.0.0"
  l3_interface_policy = { name = "default-l3-fabric" }
}
```

> 🔒 Creating fabric policies is typically a fabric-scoped action, distinct from tenant administration. Once the policy exists, delegate ongoing management to a role scoped to fabric-policy write privilege. Prefer signature-based (X.509) auth for automation to avoid APIC login-rate thresholds.
</details>

<details><summary><strong>11 · Per-POD / fleet-wide policies via caller-side for_each</strong></summary>

```hcl
locals {
  l3_interface_policies = {
    "default"    = { name = "default-l3-fabric" }
    "pod1-fast"  = { name = "pod1-fast-convergence", bfd_isis = "enabled" }
    "pod2-fast"  = { name = "pod2-fast-convergence", bfd_isis = "enabled" }
  }
}

module "l3_interface_policies" {
  source   = "git::https://github.com/microsoftexpert/terraform-aci-l3-interface-policy.git?ref=v1.0.0"
  for_each = local.l3_interface_policies

  l3_interface_policy = each.value
}

output "l3_interface_policy_dns" {
  value = { for k, m in module.l3_interface_policies : k => m.id }
}
```

> 💡 Instantiate the module with `for_each` to manage a fleet of L3 Interface Policies — one per POD or per fabric role — from a single, auditable map.
</details>

<details><summary><strong>12 · Reading outputs for downstream wiring</strong></summary>

```hcl
module "l3_interface_policy" {
  source              = "git::https://github.com/microsoftexpert/terraform-aci-l3-interface-policy.git?ref=v1.0.0"
  l3_interface_policy = { name = "fast-convergence", bfd_isis = "enabled" }
}

output "l3_interface_policy_dn"   { value = module.l3_interface_policy.id }   # uni/fabric/l3IfP-fast-convergence
output "l3_interface_policy_name" { value = module.l3_interface_policy.name }
```

</details>

<details><summary><strong>13 · A GUI-friendly alias without a free-form description</strong></summary>

```hcl
module "l3_interface_policy" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-l3-interface-policy.git?ref=v1.0.0"

  l3_interface_policy = {
    name       = "default-l3-fabric"
    name_alias = "Default Fabric L3 Interface"
  }
}
```

> ℹ️ `name_alias` and `description` are independent — set either alone, or both, depending on how much detail the APIC GUI should surface next to the policy.
</details>

<details><summary><strong>14 · 🏗️ End-to-end composition — the fabric's full set of named L3 Interface Policies as one reviewed unit</strong></summary>

```hcl
provider "aci" {
  # configured + authenticated by the caller; insecure = false in production
}

# Fabric-wide L3 Interface Policies for two fabric roles, created together so
# the "fast convergence" posture is reviewed and versioned alongside the
# fabric-wide default rather than as a one-off, undocumented change.
locals {
  fabric_l3_interface_policies = {
    "default" = {
      name        = "default-l3-fabric"
      description = "Fabric-wide default posture — BFD for IS-IS off."
    }
    "pod1-fast-convergence" = {
      name        = "pod1-fast-convergence"
      bfd_isis    = "enabled"
      name_alias  = "POD1 Fast Convergence"
      description = "Enables BFD for IS-IS on POD1 fabric links; CHG0012345."
    }
  }
}

module "l3_interface_policy" {
  source   = "git::https://github.com/microsoftexpert/terraform-aci-l3-interface-policy.git?ref=v1.0.0"
  for_each = local.fabric_l3_interface_policies

  l3_interface_policy = each.value
}

output "l3_interface_policy_dns" {
  value = { for k, m in module.l3_interface_policy : k => m.id }
}
```

> 🏗️ This policy is a leaf in the fabric policy tree — it takes no parent DN, and, as of this module suite's current catalog, no fabric interface (port) policy group module yet exists to consume it. The `id` (DN) and `name` this module emits for each named policy are exactly what such a construct — a Fabric Policies interface/port policy group referencing an L3 Interface Policy by name to enable BFD for IS-IS on specific leaf-to-spine and spine-to-spine links — would consume once it is modeled. Until then, this composition demonstrates the caller-side pattern for managing the fabric's complete set of named L3 Interface Policies as one reviewed, versioned unit, with every DN available as an output for whatever wires into it next.
</details>

## 📥 Inputs

| Name | Type | Required | Default | Description |
|---|---|:--:|---|---|
| `l3_interface_policy` | `object({...})` | ✅ | — | The policy: `name` (required, immutable) plus `bfd_isis` and the metadata tail. |

<details><summary><strong>Full input schema (from <code>variables.tf</code>)</strong></summary>

```hcl
variable "l3_interface_policy" {
  type = object({
    name        = string                                     # REQUIRED, immutable (composes the DN), 1-64 chars
    bfd_isis    = optional(string, "disabled")               # disabled | enabled — BFD for the fabric IS-IS underlay
    annotation  = optional(string, "orchestrator:terraform") # ACI annotation marker (kept identifiable)
    name_alias  = optional(string, null)                     # GUI display alias
    description = optional(string, null)                     # free-form description
  })
  # validation: name is 1-64 chars and matches ^[a-zA-Z0-9_.:-]+$ (ACI naming rules);
  # bfd_isis is validated against the live provider's confirmed enum set.
}
```

</details>

## 🧾 Outputs

| Output | Description | Notes |
|---|---|---|
| `id` | L3 Interface Policy Distinguished Name (`uni/fabric/l3IfP-{name}`) | Primary cross-module reference — wire into a fabric port policy group's L3 Interface Policy relation. |
| `name` | Policy name | For composition / audit. |

## 🧠 Architecture Notes

- **One keystone, no children.** `aci_l3_interface_policy.this` is the single resource. The live schema exposes no relation or child object, so there is nothing else to model here.
- **Fixed-root DN, no parent wiring.** Unlike tenant-scoped modules, this policy has no `parent_dn`/`tenant_dn` attribute at all — its DN is always `uni/fabric/l3IfP-{name}`, computed by APIC.
- **Classic (SDKv2) shape, bare metadata tail.** `aci_l3_interface_policy` predates the plugin-framework migration and carries no `annotations` / `tags` lists and no `owner_key` / `owner_tag` — this module's tail is intentionally just `annotation`, `name_alias`, `description`, matching what the live schema actually exposes.
- **Immutable identity.** `l3_interface_policy.name` composes the DN and is therefore force-new: a rename destroys and recreates the policy, and any fabric port policy group relation pointing at the old DN needs to be re-pointed. The two `name` `validation` blocks reject names that violate the ACI length/character rules at plan time, not apply time.
- **Secure by omission.** The minimal call preserves the `orchestrator:terraform` annotation and leaves `bfd_isis` at `disabled` — nothing permissive is created by default.
- **A leaf in the fabric policy tree today.** No module in this suite's current catalog yet models the fabric interface (port) policy group side that would consume this policy by name; the Example Library's end-to-end composition is explicit about that gap rather than fabricating a consumer.

## 🧱 Design Principles

| Concern | Secure default | How to opt out (deliberately) |
|---|---|---|
| `l3_interface_policy.bfd_isis` | `disabled` — no BFD-for-IS-IS behavior forced onto fabric links | Set `enabled` where a design calls for faster fabric convergence, after validating in a lab POD. |
| `l3_interface_policy.annotation` | `orchestrator:terraform` — Terraform-managed objects stay identifiable in APIC | Extend the marker (e.g. add a team suffix); do not blank it. |
| Transport (provider) | This suite instructs callers to set `insecure = false` with CA trust | The provider default is `insecure = true`; do not keep it as a steady state. |
| Secrets | None accepted or emitted | n/a — the policy carries no secret material; credentials are provider config. |

## 🚀 Runbook

```bash
# From the module directory (offline, no credentials, no backend):
terraform init -backend=false
terraform validate
terraform fmt -check
```

- Pin the module by immutable tag: `?ref=v1.0.0` — never a branch.
- This module is plan-only from the library's perspective. A human runs `terraform plan` / `apply` against a sub-production APIC from their own pipeline, with a login scoped to the permissions above. No cloud apply happens here.

## 🧪 Testing

The offline proof gate for this module:

- ✅ `terraform validate` — parses the module, resolves the `l3_interface_policy` object type, runs the name and `bfd_isis` validations, and confirms every argument exists in the provider schema.
- ✅ `terraform fmt -check` — canonical formatting.
- ⛔ **Not exercised offline** (only a real `plan` / `apply` against an APIC covers these): APIC-side name-collision checks, the computed DN returned as `id`, and whether a downstream fabric port policy group's relation to this policy resolves.

## 💬 Example Output

```text
$ terraform output
id   = "uni/fabric/l3IfP-fast-convergence"
name = "fast-convergence"
```

## 🔍 Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| `l3_interface_policy.name must be 1-64 characters` | Name is empty or too long | Use a 1-64 character name. |
| `l3_interface_policy.name may contain only letters, digits, and the characters _ . : -` | Name has spaces or unsupported characters | Remove spaces/special characters (ACI naming rules). |
| `l3_interface_policy.bfd_isis must be one of: disabled, enabled` | Unsupported value | Use `disabled` or `enabled`. |
| Changing `name` wants to destroy/recreate the policy | `name` composes the DN and is immutable (force-new) | Treat a rename as a migration; re-point any fabric port policy group relation to the new DN. |
| Enabling `bfd_isis` has no visible effect on the fabric | No fabric interface (port) policy group references this policy yet | Wire this module's `id`/`name` into the relevant fabric policy group's L3 Interface Policy relation — this module only creates the policy, not the binding. |
| `Post ... 401` / authentication error | Provider not configured or wrong credentials | Configure the `aci` provider with valid credentials and `url`; prefer signature auth for automation. |
| TLS verification error against the APIC | `insecure = false` (correct) but no CA trust | Install the APIC's CA chain in the caller's trust store rather than reverting to `insecure = true`. |

## 🔗 Related Docs

- Cisco ACI provider — [`aci_l3_interface_policy`](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs/resources/l3_interface_policy)
- Cisco ACI provider — [provider configuration & authentication](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs)
- Cisco APIC object model — class `l3IfPol` (the L3 Interface Policy).
- This module's `SCOPE.md` — the cross-module contract.

---

> 💙 *"Infrastructure as Code should be standardized, consistent, and secure."*
