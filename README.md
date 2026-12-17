# terraform-tutorial

Step by step tutorial of using Terraform to create a web server in Usask AWS.

This repository is intended for University of Saskatchewan researchers deploying to a member AWS account within the Usask AWS organization, it may not work in your environment.  Please note that if you deploy the resources in this repository into your AWS account **you will start to incur charges**. You are encouraged to destroy the resources when you are done testing so that the charges do not continue to accumulate.

## What you build

By the end of the tutorial you have, in the existing VPC that the USask AWS landing zone created in your account:

- an EC2 instance named `web` in a public subnet, with a 5 GB EBS volume mounted at `/data`
- an EC2 instance named `backend` in the private subnet, with a 5 GB EBS volume mounted at `/data`
- an Application Load Balancer (ALB) in both public subnets, sending traffic to `web`
- an AWS WAF web ACL on the ALB, with three AWS managed rule groups
- a free AWS certificate for a name of your choice under `servicehosting.ca`, used for HTTPS

```
Internet --HTTPS--> WAF + ALB (public subnets 1A and 1B) --HTTP--> web (public subnet 1A) --HTTP /backend/--> backend (private subnet 1A)
```

## Steps

Each step adds one piece. Each step has its own folder with the complete Terraform configuration up to that point. You copy a few of your own files forward from the previous step, and all the steps share one Terraform state, so each `terraform apply` adds to what the earlier steps built.

| Step | What it adds |
|---|---|
| [Step 0](step0/README.md) | Tools, AWS sign-in, the S3 bucket for Terraform state, an SSH key |
| [Step 1](step1/README.md) | The `web` instance with its EBS volume |
| [Step 2](step2/README.md) | The Application Load Balancer |
| [Step 3](step3/README.md) | AWS WAF on the load balancer |
| [Step 4](step4/README.md) | HTTPS with an AWS certificate for your `servicehosting.ca` name |
| [Step 5](step5/README.md) | The `backend` instance with its EBS volume, and removing everything when you're done |

Step 4 needs two DNS records created in the `servicehosting.ca` zone, which the USask AWS team manages. Allow time for that request.

Start with [step 0](step0/README.md).