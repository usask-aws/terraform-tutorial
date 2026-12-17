# Step 2: Application Load Balancer

In this step you put an Application Load Balancer (ALB) in front of the `web` instance. The ALB is reachable from anywhere on the internet. The web instance stops accepting HTTP from campus and accepts it only from the ALB.

Terraform creates:
- a security group for the ALB
- the ALB, in both public subnets
- a target group (the list of instances the ALB sends requests to) containing `web`, with a health check
- a listener that accepts HTTP on port 80 and forwards it to the target group

Run all commands in the same terminal as before. If `echo $AWS_PROFILE` prints nothing, see the start of [step 1](../step1/README.md) to set it and log in again.

1. Copy your files from step 1

```bash
cd ../step2
cp ../step1/provider.tf ../step1/environment.auto.tfvars ../step1/.terraform.lock.hcl .
```

From now on, run Terraform only in this `step2` folder. All the steps share one Terraform state, so running `terraform apply` in an earlier step's folder would remove what the later steps built.

2. Initialize Terraform in this folder

```bash
terraform init
```

3. Look at what changed

| File | Change |
|---|---|
| `alb.tf` | New: the ALB, its security group, the target group and the listener. |
| `web.tf` | The `web_http_campus` rule is gone. `web_http_from_alb` in `alb.tf` replaces it. |
| `outputs.tf` | `web_url` is gone, because you can no longer browse to the instance directly. New: `alb_dns_name`, `alb_zone_id`, `alb_url` and `web_target_group_arn`. |

You can compare any file with the previous step's version, for example `diff ../step1/web.tf web.tf`.

About IP addresses: an ALB can't have Elastic IPs. AWS gives it a public address in each subnet, and those addresses can change at any time. You always reach an ALB by its DNS name, which AWS creates and you can't choose. In step 4 you'll point your own name at it.

4. Preview the changes

```bash
terraform plan
```

The last line should read `Plan: 8 to add, 0 to change, 1 to destroy.` The one resource destroyed is the old campus HTTP rule. The instance and its data volume are not touched.

5. Apply

```bash
terraform apply
```

Creating the ALB takes 3 to 5 minutes.

6. Test the load balancer, from anywhere

New ALB DNS names can take a minute or two to start resolving, and the instance must pass two health checks (about a minute) before the ALB sends it traffic. Until then you may get an error or a `503`.

```bash
curl $(terraform output -raw alb_url)
```

You should see `Hello from the web instance`, the page stored on the data volume. Open the `alb_url` in a browser too: it works from off campus now.

To see what the ALB sees, look at the target's health:

```bash
aws elbv2 describe-target-health --region ca-central-1 \
  --target-group-arn $(terraform output -raw web_target_group_arn) \
  --query 'TargetHealthDescriptions[].TargetHealth.State' --output text
```

It should print `healthy`.

7. Confirm the instance is no longer reachable directly

From campus, browsing to `http://<web_public_ip>/` should now time out, because only the ALB may connect on port 80. SSH from campus still works: `$(terraform output -raw ssh_web)`.

What this adds to the cost: the ALB and its two public IPv4 addresses come to roughly US$25 per month while they exist, plus a small charge for the traffic they handle.

Stopping here? Run `terraform destroy` in this folder to remove everything you've built so far, then see [the end of step 5](../step5/README.md#when-youre-finished-remove-everything) for deleting the state bucket and SSH key.

Continue on to [step 3](../step3/README.md).
