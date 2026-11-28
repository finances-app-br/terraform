# Saved CloudWatch Logs Insights queries over the BFF's request log: one JSON
# line per GraphQL request (app-bff/src/logging/requestLog.ts). They show up
# under Logs Insights → Saved queries, in the "<project_name>/" folder.
#
# The Lambda's own START/END/REPORT lines carry no `status` field, so
# `ispresent(status)` keeps only the request lines.

locals {
  bff_log_group_names = [aws_cloudwatch_log_group.lambda["bff"].name]
}

resource "aws_cloudwatch_query_definition" "bff_requests" {
  name            = "${var.project_name}/requests"
  log_group_names = local.bff_log_group_names

  # Expanding a row shows the whole entry, request and response included.
  query_string = <<-EOT
    fields @timestamp, level, coalesce(operation, fields.0) as op, status, durationMs, userId, @message
    | filter ispresent(status)
    | sort @timestamp desc
    | limit 200
  EOT
}

resource "aws_cloudwatch_query_definition" "bff_errors" {
  name            = "${var.project_name}/errors"
  log_group_names = local.bff_log_group_names

  query_string = <<-EOT
    fields @timestamp, level, coalesce(operation, fields.0) as op, status, userId, errors.0.code as code, errors.0.message as message, @message
    | filter ispresent(status) and level != "info"
    | sort @timestamp desc
    | limit 200
  EOT
}

resource "aws_cloudwatch_query_definition" "bff_latency" {
  name            = "${var.project_name}/latency"
  log_group_names = local.bff_log_group_names

  query_string = <<-EOT
    filter ispresent(status)
    | stats count(*) as calls, sum(level != "info") as failures, pct(durationMs, 50) as p50, pct(durationMs, 95) as p95, max(durationMs) as slowest by coalesce(operation, fields.0) as op
    | sort calls desc
  EOT
}
