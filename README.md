# CloudCart: Three-Tier App on AWS

A small online store deployed with Terraform, Docker and GitHub Actions.

## Architecture
```mermaid
flowchart LR
  U[User] --> N[Nginx on EC2] --> F[Flask API on EC2] --> R[(RDS PostgreSQL)]
  F --> S[SES email]
  G[GitHub Actions] --> E[ECR]
  G --> M[Systems Manager] --> F
  E --> F
```

## Tools
AWS (VPC, EC2, RDS, ECR, S3, SES, IAM, CloudWatch, SNS), Terraform, Docker, GitHub Actions

## Highlights
- Database in private subnets
- GitHub connects to AWS with OIDC, with no stored access keys
- Every push to main deploys automatically

## Problems I solved
- Database login failed: matched the app server's password with RDS
- Pipeline could not load AWS credentials: added the repository variables

## Limitations
HTTP only and no user login. Built for learning with test data.
