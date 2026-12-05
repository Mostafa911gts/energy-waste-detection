resource "aws_apigatewayv2_api" "wattwise_api_tf" {
  name          = "wattwise-backend-terraform"
  protocol_type = "HTTP"

  tags = {
    Project     = "WattWise"
    Environment = "Deployment"
  }
}

resource "aws_apigatewayv2_integration" "wattwise_integration_tf" {
  api_id                 = aws_apigatewayv2_api.wattwise_api_tf.id
  integration_type       = "AWS_PROXY"
  integration_uri        = aws_lambda_function.wattwise_backend_tf.invoke_arn
  integration_method     = "POST"
  payload_format_version = "2.0"
  timeout_milliseconds   = 30000
}

resource "aws_apigatewayv2_route" "wattwise_route_tf" {
  api_id             = aws_apigatewayv2_api.wattwise_api_tf.id
  route_key          = "ANY /wattwise-backend"
  target             = "integrations/${aws_apigatewayv2_integration.wattwise_integration_tf.id}"
  authorization_type = "AWS_IAM"
}

resource "aws_apigatewayv2_stage" "wattwise_stage_tf" {
  api_id      = aws_apigatewayv2_api.wattwise_api_tf.id
  name        = "default"
  auto_deploy = true

  tags = {
    Project     = "WattWise"
    Environment = "Deployment"
  }
}

resource "aws_lambda_permission" "allow_apigateway_tf" {
  statement_id  = "AllowAPIGatewayInvokeTerraform"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.wattwise_backend_tf.function_name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_apigatewayv2_api.wattwise_api_tf.execution_arn}/*/*/wattwise-backend"
}