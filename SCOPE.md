# SCOPE.md — terraform-aci-l3-interface-policy

## Design intent

This module manages a single Cisco ACI **L3 Interface Policy** (`aci_l3_interface_policy`, class
`l3IfPol`, DN `uni/fabric/l3IfP-{name}`) — a fabric policy that controls whether BFD (Bidirectional
Forwarding Detection) is enabled for the IS-IS protocol running on the fabric's own Layer 3 links: the
leaf-to-spine and spine-to-spine links that carry the ACI fabric's IS-IS underlay routing. The policy is a
fixed-root object directly under `uni/fabric`; it owns no configuration of its own beyond identity and this
single protocol toggle, and it is referenced — never contained — by fabric interface (port) policy group
constructs elsewhere in the Fabric Policies tree. This module keeps that policy small, identifiable (the
`orchestrator:terraform` annotation is preserved), and secure by default (BFD for IS-IS stays off until
explicitly enabled).

## In scope

- `aci_l3_interface_policy.this` — the L3 Interface Policy (single keystone). Includes `bfd_isis` and the
  metadata tail this resource's live schema actually exposes: `annotation`, `name_alias`, `description`.

## Out of scope / consumed by DN

- The fabric interface (port) policy group constructs that bind this policy to specific leaf-to-spine and
  spine-to-spine fabric links — a Fabric Policies construct distinct from the tenant/access-policy tree.
  Those constructs reference this policy **by name**, not the other way around, and this module suite's
  current catalog does not yet include a dedicated sibling module for that consuming side. This module only
  emits the policy's `id` (DN) and `name` for whatever consumes it, today or once that module exists.

## Consumes

| Input | Type | Source module |
|---|---|---|
| `l3_interface_policy` | `object({ name, bfd_isis, annotation, name_alias, description })` | caller |

The L3 Interface Policy is a fabric-policy-root object — it takes **no** parent DN, and it never takes
credentials or the APIC URL (those are provider/caller configuration).

## 🔑 Required APIC Roles & Privileges

- **Create / delete an L3 Interface Policy:** the `admin` role, or a custom role with fabric-policy write
  privilege (the `fabric-admin` scope) — Fabric Policies are shared fabric infrastructure, not
  tenant-scoped, and are typically not delegable to a narrower tenant security domain.
- **Day-2 management:** may be delegated to a custom role scoped to fabric-policy write privilege without
  full fabric-admin rights, where the APIC's RBAC configuration supports that narrower delegation.
- **Referencing fabric interface policy groups:** **read** on this policy so a fabric port policy group's
  L3 Interface Policy relation can resolve it.

## Cisco ACI Prerequisites

- A reachable APIC (`ACI_URL`) whose version is compatible with the `~> 2.20` provider, configured and
  authenticated by the caller (never in this module).
- In production, the provider set with `insecure = false` and proper CA trust (the provider default
  `insecure = true` is not a safe steady state).
- No parent object is required — `uni/fabric` always exists on a running APIC.
- Any fabric interface (port) policy group that will reference this policy is owned and created
  independently — it is a prerequisite for the *relation* to have effect, not for creating this object.

## Emits

| Output | Description | Consumed by |
|---|---|---|
| `id` | L3 Interface Policy DN (`uni/fabric/l3IfP-{name}`) | fabric interface (port) policy group constructs (via their L3 Interface Policy relation) |
| `name` | Policy name | composition / audit |

## Provider gotchas

- `name` composes the DN and is immutable (force-new) — a change replaces the policy, and any fabric port
  policy group relation still pointing at its old DN needs to be re-pointed.
- `aci_l3_interface_policy` is a **classic (SDKv2)** resource — confirmed against the live provider's own
  validator, which rejects an invalid `bfd_isis` value with the classic `expected bfd_isis to be one of
  [...], got ...` phrasing rather than the plugin-framework's `Attribute ... value must be one of` form. It
  carries no `relation_to_*` typed attributes and no protocol-v6 migration banner.
- **No `owner_key`, `owner_tag`, `annotations`, or `tags`** on this resource. Confirmed against both the
  live provider schema (`terraform providers schema -json`) and the provider documentation: the schema
  stops at `name`, `bfd_isis`, `annotation`, `name_alias`, `description`, `id` — nothing more. Unlike most
  modules in this suite, this module's metadata tail is intentionally the bare trio; nothing was added to
  compensate for the fields this resource does not have.
- **No `parent_dn` / `tenant_dn` attribute of any kind** — confirmed against the live provider schema. The
  DN is fixed directly under `uni/fabric`, computed by APIC from `name` alone; there is nothing to wire as
  a parent.
- `bfd_isis` enum confirmed against the live provider's own validator: `disabled`, `enabled` (default
  `disabled`).
- `validate_relation_dn` (provider default `true`) is not exercised by this module directly — it has no
  relation of its own — but it does govern whether a downstream fabric port policy group's reference to
  this policy's DN resolves.

## Design decisions

- Per this module suite's standalone-keystone convention, the single resource is
  `aci_l3_interface_policy.this` and the policy `id` (its DN) is emitted first for cross-module wiring.
- Per this suite's secure-by-default convention, the minimal call preserves the `orchestrator:terraform`
  annotation and leaves `bfd_isis` at `disabled` — the provider's own conservative default, introducing no
  permissive posture.
- Per this suite's type-is-the-contract convention, `bfd_isis` is validated at plan time against the value
  set confirmed on the live provider schema, and `name` is length/character validated.
- Per this suite's module-coherence convention, no child or relationship resource is modeled here — the
  live schema exposes none, and the consuming side (fabric interface policy groups) is owned elsewhere.
- Per this suite's scope convention, the policy takes no parent DN and no provider configuration — scope is
  the object's own fixed DN under `uni/fabric`, and authentication is the caller's concern.
