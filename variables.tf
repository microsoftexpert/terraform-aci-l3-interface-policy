variable "l3_interface_policy" {
  description = <<-EOT
    The ACI L3 Interface Policy to manage (resource aci_l3_interface_policy,
    class l3IfPol, DN uni/fabric/l3IfP-{name}).

    An L3 Interface Policy is a fabric policy that controls whether BFD
    (Bidirectional Forwarding Detection) is enabled for the IS-IS protocol
    running on the fabric's own Layer 3 links — the leaf-to-spine and
    spine-to-spine links that carry the ACI fabric's IS-IS underlay routing.
    It is a fixed-root object directly under `uni/fabric`; it takes no parent
    DN. The minimal call (only `name`) produces the safe object: BFD for
    IS-IS disabled (the provider's own conservative default) and the
    Terraform orchestrator annotation preserved.

    object({
      name        = string                                     # REQUIRED. Policy name; immutable (composes the DN) — a change forces replacement. 1-64 chars.
      bfd_isis    = optional(string, "disabled")               # disabled | enabled. BFD for the fabric's IS-IS underlay on the links this policy is attached to.
      annotation  = optional(string, "orchestrator:terraform") # ACI annotation marker; preserved so Terraform-managed objects are identifiable in APIC.
      name_alias  = optional(string, null)                     # Display alias shown in the APIC GUI.
      description = optional(string, null)                     # Free-form description.
    })

    Note: unlike most resources in this suite, the live schema for
    aci_l3_interface_policy exposes only this bare metadata trio — there is
    no owner_key, owner_tag, annotations, or tags on this resource.
  EOT

  type = object({
    name        = string
    bfd_isis    = optional(string, "disabled")
    annotation  = optional(string, "orchestrator:terraform")
    name_alias  = optional(string, null)
    description = optional(string, null)
  })

  validation {
    condition     = length(var.l3_interface_policy.name) >= 1 && length(var.l3_interface_policy.name) <= 64
    error_message = "l3_interface_policy.name must be 1-64 characters (the ACI managed-object name limit)."
  }

  validation {
    condition     = can(regex("^[a-zA-Z0-9_.:-]+$", var.l3_interface_policy.name))
    error_message = "l3_interface_policy.name may contain only letters, digits, and the characters _ . : - (ACI naming rules; no spaces)."
  }

  validation {
    condition     = contains(["disabled", "enabled"], var.l3_interface_policy.bfd_isis)
    error_message = "l3_interface_policy.bfd_isis must be one of: disabled, enabled."
  }
}
