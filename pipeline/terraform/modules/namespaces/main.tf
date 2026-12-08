variable "names" { type = list(string) }

resource "kubernetes_namespace" "this" {
  for_each = toset(var.names)
  metadata {
    name = each.key
    labels = {
      "istio-injection"                    = "enabled"
      "pod-security.kubernetes.io/enforce" = "restricted"
    }
  }
}
