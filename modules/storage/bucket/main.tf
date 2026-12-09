resource "ccp_object_bucket" "this" {
  provider  = ccp
  name      = var.name
  region    = var.region
  is_public = var.is_public
  tags      = var.tags

  # Mode de chiffrement, fixé à la création (cetic-cloud-platform#1995).
  encryption_mode = var.encryption_mode

  # Règles CORS (accès direct depuis un navigateur). Liste vide = CORS non géré
  # par ce module : une configuration posée ailleurs n'est pas touchée.
  dynamic "cors_rule" {
    for_each = var.cors_rules
    content {
      allowed_origins = cors_rule.value.allowed_origins
      allowed_methods = cors_rule.value.allowed_methods
      allowed_headers = cors_rule.value.allowed_headers
      expose_headers  = cors_rule.value.expose_headers
      max_age_seconds = cors_rule.value.max_age_seconds
      description     = cors_rule.value.description
    }
  }

  # Versionnage (cetic-cloud-platform#1923). null = non géré par ce module : un
  # réglage posé ailleurs n'est pas touché. Jamais désactivé : repasser à null
  # arrête la gestion, le bucket garde son versionnage.
  dynamic "versioning" {
    for_each = var.versioning == null ? [] : [var.versioning]
    content {
      status                             = versioning.value.status
      noncurrent_version_expiration_days = versioning.value.noncurrent_version_expiration_days
    }
  }

  lifecycle {
    precondition {
      condition     = var.is_public != true || var.encryption_mode != "sse_c"
      error_message = "Un bucket chiffré avec une clé fournie par le client ne peut pas être public : mettez is_public = false, ou utilisez encryption_mode = \"none\"."
    }
  }
}

# Clés scopées (subusers) — tenant-wide en v1, mais scopées par access_level.
# Note : v1 = tenant-wide ; per-bucket policies viendront en v2 (cf. backlog).
resource "ccp_object_storage_key" "scoped" {
  provider = ccp
  for_each = var.scoped_keys

  region       = var.region
  label        = each.key
  access_level = each.value.access_level

  # Le bucket doit exister avant la création des clés (même région)
  depends_on = [ccp_object_bucket.this]
}
