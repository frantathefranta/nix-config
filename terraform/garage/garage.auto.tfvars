buckets = {
  kubernetes                = {}
  kopiur                    = {}
  neon-homeassistant-backup = {}
}

access_keys = {
  kubernetes                = { name = "kubernetes" }
  kopiur                    = { name = "kopiur" }
  neon-homeassistant-backup = { name = "neon-homeassistant-backup" }
}

bucket_permissions = {
  kubernetes = {
    bucket = "kubernetes"
    key    = "kubernetes"
    # read/write default true, owner false
  }
  kopiur = {
    bucket = "kopiur"
    key    = "kopiur"
  }
  neon-homeassistant-backup = {
    bucket = "neon-homeassistant-backup"
    key    = "neon-homeassistant-backup"
  }
}
