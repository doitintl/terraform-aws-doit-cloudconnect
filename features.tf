locals {
  role_name = coalesce(
    try(data.doit_cloudconnect_v2_aws_requirements.this.identity.role_name, null),
    "doitintl_dci_cloudconnect",
  )

  feature_name_to_id = {
    "fsk8s_auto_connect"                              = "fsk8s_auto_connect"
    "ps4commitment_core"                              = "ps4commitment_core"
    "ps4commitment_purchase"                          = "ps4commitment_purchase"
    "spot-scaling"                                    = "spot-scaling"
    "real-time-data"                                  = "real-time-data"
    "composer"                                        = "composer"
    "expert_advice"                                   = "expert-advice"
    "expert-advice"                                   = "expert-advice"
    "attribute"                                       = "attribute"
    "perfectscale for spot"                           = "spot-scaling"
    "kubernetes auto connect clusters"                = "fsk8s_auto_connect"
    "perfectscale for commitments - read & recommend" = "ps4commitment_core"
    "perfectscale for commitments - purchases"        = "ps4commitment_purchase"
    "real-time anomalies"                             = "real-time-data"
    "dci composer"                                    = "composer"
    "expert advice"                                   = "expert-advice"
    "reflex"                                          = "reflex"
  }

  additional_feature_ids = distinct([
    for feature in var.additional_features :
    local.feature_name_to_id[lower(trimspace(feature))]
  ])

  final_feature_list            = distinct(concat(["core"], local.additional_feature_ids))
  cloudconnect_enabled_features = local.additional_feature_ids

  real_time_data_enabled       = contains(local.additional_feature_ids, "real-time-data")
  real_time_data_config        = lookup(var.feature_config, "real-time-data", {})
  real_time_data_bucket_name   = lookup(local.real_time_data_config, "bucket_name", "")
  real_time_data_bucket_region = lookup(local.real_time_data_config, "bucket_region", "")
}
