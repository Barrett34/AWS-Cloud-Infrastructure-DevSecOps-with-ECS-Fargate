
resource "aws_iam_role" "github_actions" {
  name = "techchallenge1-github-actions-role"

  description = "Allows GitHub Actions production environment to deploy Tech Challenge 1 to AWS ECS"


  assume_role_policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Effect = "Allow"

        Principal = {
          Federated = "arn:aws:iam::190771706951:oidc-provider/token.actions.githubusercontent.com"
        }

        Action = "sts:AssumeRoleWithWebIdentity"

        Condition = {
          StringEquals = {
            "token.actions.githubusercontent.com:aud" = "sts.amazonaws.com"
            "token.actions.githubusercontent.com:sub" = "repo:Barrett34@49697632/devops-tech-challenge1@1333306754:environment:production"
          }
        }
      }
    ]
  })


}



resource "aws_iam_role_policy" "github_actions_deploy" {
  name = "techchallenge1-github-actions-deploy-policy"
  role = aws_iam_role.github_actions.id

  policy = file("${path.module}/github-deploy-policy.json")
}