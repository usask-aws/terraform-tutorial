# Step 5: Backend instance in the private subnet

In this step you add a second instance, named `backend`, in the private subnet, with its own 5 GB EBS volume mounted at `/data`. It has no public IP address and no route to the internet: only the web instance can reach it. nginx on `web` passes requests for `/backend/` on to `backend`, so you can follow a request from your browser through the load balancer and `web` to `backend`.

Terraform creates:
- a security group for `backend`
- the 5 GB EBS data volume for `backend`
- the `backend` instance, running Amazon Linux 2023 and nginx, and the volume attachment
- a rule allowing `web` to SSH to `backend`, so you can use `web` as a jump host

And replaces:
- the `web` instance. Its first-boot script now includes the backend's address, and the script only runs on first boot, so Terraform builds a new instance. The `web` data volume is kept and attached to the new instance.

Run all commands in the same terminal as before. If `echo $AWS_PROFILE` prints nothing, see the start of [step 1](../step1/README.md) to set it and log in again.

1. Copy your files from step 4

```bash
cd ../step5
cp ../step4/provider.tf ../step4/environment.auto.tfvars ../step4/.terraform.lock.hcl .
```

From now on, run Terraform only in this `step5` folder. All the steps share one Terraform state, so running `terraform apply` in an earlier step's folder would remove what the later steps built.

2. Initialize Terraform in this folder

```bash
terraform init
```

3. Look at what changed

| File | Change |
|---|---|
| `backend.tf` | New: the backend's security group and rules, data volume, instance and volume attachment, plus the rule that lets `web` SSH to `backend`. |
| `backend_user_data.sh.tftpl` | New: the backend's first-boot script. The same as web's, with a different page. |
| `web_user_data.sh.tftpl` | nginx gets a `location /backend/` block that passes requests on to the backend's private IP address. |
| `web.tf` | Passes `backend_private_ip` into web's first-boot script. |
| `outputs.tf` | New: `backend_instance_id`, `backend_private_ip` and `ssh_backend`. |

Look at the backend's security group rules in `backend.tf`: no rule mentions the internet. HTTP and SSH are allowed only from the web instance's security group, and outbound traffic is allowed only to S3 and to addresses inside the VPC. The private subnet has no internet access, so `dnf` reaches the Amazon Linux package repository, which is stored in Amazon S3, through the VPC's S3 gateway endpoint.

4. Preview the changes

```bash
terraform plan
```

The last line should read `Plan: 12 to add, 0 to change, 3 to destroy.` The three destroyed resources are the old `web` instance and its two attachments (to the data volume and to the load balancer's target group). Look for `aws_instance.web must be replaced` and `user_data ... # forces replacement` in the plan. `aws_ebs_volume.web_data` is not in the list: the data volume is kept.

5. Apply

```bash
terraform apply
```

While `web` is replaced, your site is down for a few minutes. On a real service you'd plan for that.

6. Test the full path

Wait about 3 minutes for both instances to finish their first-boot scripts. Then:

```bash
DOMAIN=$(terraform output -raw domain_name)
curl -s "https://$DOMAIN/"
curl -s "https://$DOMAIN/backend/"
```

The first command still shows `Hello from the web instance`. The `web` instance is new, but the page lives on the `web` data volume, which was kept. The second shows `Hello from the backend instance`, fetched by `web` from `backend` over the private network.

If `/backend/` returns `502 Bad Gateway`, nginx on `backend` isn't running. Log in to `backend` (next item) and look at its first-boot output in `/var/log/cloud-init-output.log`.

7. Log in to the backend (on campus only)

There is no direct route to `backend`, so ssh connects to `web` first and jumps from there. The command contains quotes, so run it with `eval`:

```bash
eval "$(terraform output -raw ssh_backend)"
```

`web` is a new instance with a new IP address, so ssh asks about the host key for `web` and then for `backend`; answer `yes` both times. Then, on `backend`:

```bash
df -h /data              # the backend's 5 GB volume
cat /data/www/index.html # the page nginx is serving
exit
```

What this adds to the cost: the backend instance and its volumes come to roughly US$10 per month while they exist.

## When you're finished: remove everything

Everything from steps 1 to 5 costs roughly US$60 per month, plus charges for the traffic it handles. When you're done with the tutorial:

1. Destroy the resources, from this `step5` folder:

```bash
terraform destroy
```

The plan should read `Plan: 0 to add, 0 to change, 31 to destroy.` Type `yes`. It takes about 5 minutes. The EBS data volumes are deleted too, along with the files on them.

2. Ask for the DNS records to be removed

Submit a DNS request for the `servicehosting.ca` zone to the USask AWS team to remove the two records from step 4: the validation CNAME and the alias A record for your `domain_name`. A name left pointing at a deleted load balancer is a security risk.

3. Optional: delete the state bucket

The state file now lists no resources. If you won't use Terraform in this account again, delete the bucket from step 0. Versioning keeps every old copy of the state file, so empty the bucket first: in the AWS console, open **S3**, select the bucket, choose **Empty** and confirm, then choose **Delete**.

You can also delete the SSH key from step 0: `rm ~/.ssh/tftutorial ~/.ssh/tftutorial.pub`.
