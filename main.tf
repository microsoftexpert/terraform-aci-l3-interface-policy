# ── Keystone: the L3 Interface Policy ───────────────────────────────────────────
# The L3 Interface Policy (l3IfPol) is a fabric policy; its id is the
# Distinguished Name uni/fabric/l3IfP-{name}. It is a fixed-root object directly
# under uni/fabric — there is no parent DN to wire. `name` composes the DN and is
# immutable — a change forces a new policy.
resource "aci_l3_interface_policy" "this" {
  name = var.l3_interface_policy.name

  # Fabric IS-IS underlay posture — BFD for IS-IS on this policy's links.
  bfd_isis = var.l3_interface_policy.bfd_isis

  # Metadata tail. The live schema for this resource exposes only annotation /
  # name_alias / description — no owner_key, owner_tag, annotations, or tags.
  annotation  = var.l3_interface_policy.annotation
  name_alias  = var.l3_interface_policy.name_alias
  description = var.l3_interface_policy.description
}
