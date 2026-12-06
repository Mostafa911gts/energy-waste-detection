resource "aws_ecr_repository" "wattwise_inference" {
  name                 = "wattwise-inference"
  image_tag_mutability = "MUTABLE"

  image_scanning_configuration {
    scan_on_push = true
  }

  encryption_configuration {
    encryption_type = "AES256"
  }

  tags = {
    Project     = "WattWise"
    Environment = "Deployment"
  }
}

resource "aws_sagemaker_model" "wattwise_model" {
  name               = "wattwise-energy-model"
  execution_role_arn = var.lab_role_arn

  primary_container {
    image = "${aws_ecr_repository.wattwise_inference.repository_url}:v2"
  }

  tags = {
    Project     = "WattWise"
    Environment = "Deployment"
  }
}

resource "aws_sagemaker_endpoint_configuration" "wattwise_endpoint_config" {
  name = "wattwise-endpoint-config"

  production_variants {
    variant_name           = "WattWiseVariant"
    model_name             = aws_sagemaker_model.wattwise_model.name
    instance_type          = "ml.m5.large"
    initial_instance_count = 1
  }

  tags = {
    Project     = "WattWise"
    Environment = "Deployment"
  }
}

resource "aws_sagemaker_endpoint" "wattwise_endpoint" {
  name                 = "wattwise-energy-endpoint"
  endpoint_config_name = aws_sagemaker_endpoint_configuration.wattwise_endpoint_config.name

  tags = {
    Project     = "WattWise"
    Environment = "Deployment"
  }
}

data "archive_file" "lambda_zip" {
  type        = "zip"
  source_file = "${path.module}/lambda_function.py"
  output_path = "${path.module}/lambda_function.zip"
}

resource "aws_lambda_function" "wattwise_backend_tf" {
  function_name    = "wattwise-backend-terraform"
  role             = var.lab_role_arn
  handler          = "lambda_function.lambda_handler"
  runtime          = "python3.13"
  filename         = data.archive_file.lambda_zip.output_path
  source_code_hash = data.archive_file.lambda_zip.output_base64sha256
  timeout          = 30
  memory_size      = 128

  tags = {
    Project     = "WattWise"
    Environment = "Deployment"
  }
}

resource "aws_ecr_repository" "wattwise_api" {
  name                 = "wattwise-api"
  image_tag_mutability = "MUTABLE"

  image_scanning_configuration {
    scan_on_push = true
  }

  encryption_configuration {
    encryption_type = "AES256"
  }

  tags = {
    Project     = "WattWise"
    Environment = "Deployment"
  }
}

resource "aws_ecs_cluster" "wattwise_cluster" {
  name = "wattwise-cluster"

  tags = {
    Project     = "WattWise"
    Environment = "Deployment"
  }
}

resource "aws_cloudwatch_log_group" "wattwise_ecs_logs" {
  name              = "/ecs/wattwise-api"
  retention_in_days = 7

  tags = {
    Project     = "WattWise"
    Environment = "Deployment"
  }
}

resource "aws_ecs_task_definition" "wattwise_task" {
  family                   = "wattwise-api-task"
  network_mode             = "awsvpc"
  requires_compatibilities = ["FARGATE"]
  cpu                      = "256"
  memory                   = "512"

  execution_role_arn = var.lab_role_arn
  task_role_arn      = var.lab_role_arn

  container_definitions = jsonencode([
    {
      name      = "wattwise-api"
      image     = "${aws_ecr_repository.wattwise_api.repository_url}:latest"
      essential = true

      portMappings = [
        {
          containerPort = 8000
          hostPort      = 8000
          protocol      = "tcp"
        }
      ]

      environment = [
        {
          name  = "SAGEMAKER_ENDPOINT_NAME"
          value = "wattwise-energy-endpoint"
        },
        {
          name  = "API_GATEWAY_URL"
          value = "${aws_apigatewayv2_stage.wattwise_stage_tf.invoke_url}/wattwise-backend"
        },
        {
          name  = "GMAIL_ADDRESS"
          value = var.gmail_address
        },
        {
          name  = "ALERT_RECIPIENTS"
          value = var.alert_recipients
        }
      ]

      secrets = [
        {
          name      = "GMAIL_APP_PASSWORD"
          valueFrom = aws_secretsmanager_secret.wattwise_gmail.arn
        }
      ]

      logConfiguration = {
        logDriver = "awslogs"
        options = {
          "awslogs-group"         = aws_cloudwatch_log_group.wattwise_ecs_logs.name
          "awslogs-region"        = "us-east-1"
          "awslogs-stream-prefix" = "ecs"
        }
      }
    }
  ])

  tags = {
    Project     = "WattWise"
    Environment = "Deployment"
  }
}

resource "aws_security_group" "wattwise_ecs_sg" {
  name        = "wattwise-ecs-sg"
  description = "Security group for WattWise ECS API"
  vpc_id      = var.vpc_id

  ingress {
    description = "FastAPI access"
    from_port   = 8000
    to_port     = 8000
    protocol    = "tcp"
    cidr_blocks = [var.allowed_cidr]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Project     = "WattWise"
    Environment = "Deployment"
  }
}

resource "aws_ecs_service" "wattwise_service" {
  name            = "wattwise-api-service"
  cluster         = aws_ecs_cluster.wattwise_cluster.id
  task_definition = aws_ecs_task_definition.wattwise_task.arn
  desired_count   = 0
  launch_type     = "FARGATE"

  network_configuration {
    subnets = var.subnet_ids

    security_groups = [
      aws_security_group.wattwise_ecs_sg.id
    ]

    assign_public_ip = true
  }

  tags = {
    Project     = "WattWise"
    Environment = "Deployment"
  }
}

resource "aws_secretsmanager_secret" "wattwise_gmail" {
  name        = "wattwise/gmail"
  description = "Gmail credentials for WattWise alerts"

  tags = {
    Project     = "WattWise"
    Environment = "Deployment"
  }
}
