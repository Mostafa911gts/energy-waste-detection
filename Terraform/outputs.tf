output "ecr_repository_url" {
  description = "WattWise ECR Repository URL"
  value       = aws_ecr_repository.wattwise_inference.repository_url
}

output "ecr_repository_arn" {
  description = "WattWise ECR Repository ARN"
  value       = aws_ecr_repository.wattwise_inference.arn
}

output "api_gateway_url" {
  description = "WattWise API Gateway URL"
  value       = "${aws_apigatewayv2_stage.wattwise_stage_tf.invoke_url}/wattwise-backend"
}

output "lambda_function_name" {
  description = "WattWise Lambda Function Name"
  value       = aws_lambda_function.wattwise_backend_tf.function_name
}