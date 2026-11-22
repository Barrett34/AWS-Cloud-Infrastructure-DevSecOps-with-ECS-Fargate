# FRONTEND AUTOSCALING
# --------------------------------------

# Tell app auto scaling that the frontend ECS service
# can scale between 1 and 4 running tasks

resource "aws_appautoscaling_target" "frontend" {
  max_capacity       = 4
  min_capacity       = 0
  resource_id        = "service/${aws_ecs_cluster.main.name}/${aws_ecs_service.frontend.name}"
  scalable_dimension = "ecs:service:DesiredCount"
  service_namespace  = "ecs"
}

# Keep the frontend service around 50% average CPU utilization.

resource "aws_appautoscaling_policy" "frontend_cpu" {
  name               = "techchallenge1-frontend-cpu-scaling"
  policy_type        = "TargetTrackingScaling"
  resource_id        = aws_appautoscaling_target.frontend.resource_id
  scalable_dimension = aws_appautoscaling_target.frontend.scalable_dimension
  service_namespace  = aws_appautoscaling_target.frontend.service_namespace

  target_tracking_scaling_policy_configuration {
    target_value = 50.0

    predefined_metric_specification {
      predefined_metric_type = "ECSServiceAverageCPUUtilization"
    }

    # Give ECS time to stabilize after scaling out or scaling in
    scale_out_cooldown = 60
    scale_in_cooldown  = 60
  }
}

# BACKEND AUTO SCALING
# --------------------------------------------------

# Tell Application Auto Scaling that the backend ECS service
# can scale between 1 and 4 running tasks.

resource "aws_appautoscaling_target" "backend" {
  max_capacity       = 4
  min_capacity       = 0
  resource_id        = "service/${aws_ecs_cluster.main.name}/${aws_ecs_service.backend.name}"
  scalable_dimension = "ecs:service:DesiredCount"
  service_namespace  = "ecs"
}

# Keep the backend service around 50% average CPU utilization.

resource "aws_appautoscaling_policy" "backend_cpu" {
  name               = "techchallenge1-backend-cpu-scaling"
  policy_type        = "TargetTrackingScaling"
  resource_id        = aws_appautoscaling_target.backend.resource_id
  scalable_dimension = aws_appautoscaling_target.backend.scalable_dimension
  service_namespace  = aws_appautoscaling_target.backend.service_namespace

  target_tracking_scaling_policy_configuration {
    target_value = 50.0

    predefined_metric_specification {
      predefined_metric_type = "ECSServiceAverageCPUUtilization"
    }

    scale_out_cooldown = 60
    scale_in_cooldown  = 60
  }
}