moved {
  from = aws_iam_role_policy.partner_access
  to   = aws_iam_role_policy.inline["PartnerAccess"]
}

moved {
  from = aws_iam_policy.core
  to   = aws_iam_policy.managed["core"]
}

moved {
  from = aws_iam_role_policy_attachment.core
  to   = aws_iam_role_policy_attachment.managed["core"]
}

moved {
  from = aws_iam_policy.write[0]
  to   = aws_iam_policy.managed["write"]
}

moved {
  from = aws_iam_role_policy_attachment.write[0]
  to   = aws_iam_role_policy_attachment.managed["write"]
}

moved {
  from = aws_iam_policy.real_time_data[0]
  to   = aws_iam_policy.managed["real-time-data"]
}

moved {
  from = aws_iam_role_policy_attachment.real_time_data[0]
  to   = aws_iam_role_policy_attachment.managed["real-time-data"]
}

moved {
  from = aws_iam_policy.composer[0]
  to   = aws_iam_policy.managed["composer"]
}

moved {
  from = aws_iam_role_policy_attachment.composer[0]
  to   = aws_iam_role_policy_attachment.managed["composer"]
}

moved {
  from = aws_iam_policy.attribute[0]
  to   = aws_iam_policy.managed["attribute"]
}

moved {
  from = aws_iam_role_policy_attachment.attribute[0]
  to   = aws_iam_role_policy_attachment.managed["attribute"]
}

moved {
  from = aws_iam_policy.reflex[0]
  to   = aws_iam_policy.managed["reflex"]
}

moved {
  from = aws_iam_role_policy_attachment.reflex[0]
  to   = aws_iam_role_policy_attachment.managed["reflex"]
}

moved {
  from = aws_iam_role_policy_attachment.aws_managed["SecurityAudit"]
  to   = aws_iam_role_policy_attachment.aws_managed["arn:aws:iam::aws:policy/SecurityAudit"]
}

moved {
  from = aws_iam_role_policy_attachment.aws_managed["AWSSavingsPlansReadOnlyAccess"]
  to   = aws_iam_role_policy_attachment.aws_managed["arn:aws:iam::aws:policy/AWSSavingsPlansReadOnlyAccess"]
}

moved {
  from = aws_iam_role_policy_attachment.aws_managed["AWSBillingReadOnlyAccess"]
  to   = aws_iam_role_policy_attachment.aws_managed["arn:aws:iam::aws:policy/AWSBillingReadOnlyAccess"]
}

moved {
  from = aws_iam_role.asg_opt[0]
  to   = aws_iam_role.auxiliary["spot-scaling-asg-opt"]
}

moved {
  from = aws_iam_role_policy.asg_opt[0]
  to   = aws_iam_role_policy.auxiliary_inline["spot-scaling-asg-opt/doitintl-asg-opt"]
}

moved {
  from = aws_iam_openid_connect_provider.support_cre[0]
  to   = aws_iam_openid_connect_provider.this["support-cre"]
}

moved {
  from = aws_iam_openid_connect_provider.concedefy[0]
  to   = aws_iam_openid_connect_provider.this["concedefy"]
}

moved {
  from = aws_iam_role.support_gateway[0]
  to   = aws_iam_role.auxiliary["support-gateway"]
}

moved {
  from = aws_iam_role_policy.support_gateway_inline[0]
  to   = aws_iam_role_policy.auxiliary_inline["support-gateway/inline"]
}

moved {
  from = aws_iam_role.support_diagnostics[0]
  to   = aws_iam_role.auxiliary["support-diagnostics"]
}

moved {
  from = aws_iam_role_policy_attachment.support_diagnostics[0]
  to   = aws_iam_role_policy_attachment.auxiliary_managed["support-diagnostics/arn:aws:iam::aws:policy/AWSPartnerLedSupportReadOnlyAccess"]
}

moved {
  from = aws_iam_role_policy_attachment.support_gateway["arn:aws:iam::aws:policy/AmazonOpenSearchIngestionReadOnlyAccess"]
  to   = aws_iam_role_policy_attachment.auxiliary_managed["support-gateway/arn:aws:iam::aws:policy/AmazonOpenSearchIngestionReadOnlyAccess"]
}

moved {
  from = aws_iam_role_policy_attachment.support_gateway["arn:aws:iam::aws:policy/AmazonRDSPerformanceInsightsReadOnly"]
  to   = aws_iam_role_policy_attachment.auxiliary_managed["support-gateway/arn:aws:iam::aws:policy/AmazonRDSPerformanceInsightsReadOnly"]
}

moved {
  from = aws_iam_role_policy_attachment.support_gateway["arn:aws:iam::aws:policy/AWSBillingReadOnlyAccess"]
  to   = aws_iam_role_policy_attachment.auxiliary_managed["support-gateway/arn:aws:iam::aws:policy/AWSBillingReadOnlyAccess"]
}

moved {
  from = aws_iam_role_policy_attachment.support_gateway["arn:aws:iam::aws:policy/AWSCloudShellFullAccess"]
  to   = aws_iam_role_policy_attachment.auxiliary_managed["support-gateway/arn:aws:iam::aws:policy/AWSCloudShellFullAccess"]
}

moved {
  from = aws_iam_role_policy_attachment.support_gateway["arn:aws:iam::aws:policy/AWSPartnerLedSupportReadOnlyAccess"]
  to   = aws_iam_role_policy_attachment.auxiliary_managed["support-gateway/arn:aws:iam::aws:policy/AWSPartnerLedSupportReadOnlyAccess"]
}

moved {
  from = aws_iam_role_policy_attachment.support_gateway["arn:aws:iam::aws:policy/AWSSupportAccess"]
  to   = aws_iam_role_policy_attachment.auxiliary_managed["support-gateway/arn:aws:iam::aws:policy/AWSSupportAccess"]
}

moved {
  from = aws_iam_role_policy_attachment.support_gateway["arn:aws:iam::aws:policy/CloudWatchReadOnlyAccess"]
  to   = aws_iam_role_policy_attachment.auxiliary_managed["support-gateway/arn:aws:iam::aws:policy/CloudWatchReadOnlyAccess"]
}

moved {
  from = aws_iam_role_policy_attachment.support_gateway["arn:aws:iam::aws:policy/job-function/ViewOnlyAccess"]
  to   = aws_iam_role_policy_attachment.auxiliary_managed["support-gateway/arn:aws:iam::aws:policy/job-function/ViewOnlyAccess"]
}

moved {
  from = aws_iam_role_policy_attachment.support_gateway["arn:aws:iam::aws:policy/SecurityAudit"]
  to   = aws_iam_role_policy_attachment.auxiliary_managed["support-gateway/arn:aws:iam::aws:policy/SecurityAudit"]
}

moved {
  from = aws_iam_policy.findings[0]
  to   = aws_iam_policy.managed["findings"]
}

moved {
  from = aws_iam_role_policy_attachment.findings[0]
  to   = aws_iam_role_policy_attachment.managed["findings"]
}
