output "id" {
  description = <<-EOT
    Distinguished Name (DN) of the L3 Interface Policy — uni/fabric/l3IfP-{name}.
    This is the primary cross-module reference: pass it (or `name`) to whatever
    fabric interface (port) policy group construct binds this policy to specific
    leaf-to-spine and spine-to-spine fabric links.
  EOT
  value       = aci_l3_interface_policy.this.id
}

output "name" {
  description = "The L3 Interface Policy name (l3IfPol.name)."
  value       = aci_l3_interface_policy.this.name
}
