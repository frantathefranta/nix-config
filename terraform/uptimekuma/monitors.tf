resource "uptimekuma_monitor_push" "monitors" {
  for_each = var.push_monitors

  name             = each.value.name
  interval         = each.value.interval
  notification_ids = [for n in each.value.notifications : local.notification_ids[n]]
}

resource "uptimekuma_monitor_http" "home_assistant" {
  name                  = "Home Assistant"
  url                   = "https://hass.infra.franta.us/"
  interval              = 60
  timeout               = 10
  max_retries           = 2
  accepted_status_codes = ["200-299"]
  ignore_tls            = false
  notification_ids      = [local.notification_ids.pushover]
}
