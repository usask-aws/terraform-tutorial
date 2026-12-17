# Step 1: Web instance with EBS storage

In this step you create your first EC2 instance, named `web`, in a public subnet. Terraform also creates a 5 GB EBS volume, attaches it to the instance and mounts it at `/data`. The instance runs the nginx web server, which serves a page stored on that volume.

Terraform creates:
- a security group (firewall) for the instance
- an SSH key pair, from the key you made in step 0
- the 5 GB EBS data volume
- the `web` instance, running Amazon Linux 2023, and the volume attachment

The VPC and subnets already exist in your account; the USask AWS landing zone created them. Terraform only looks them up (see `network.tf`).

You should still be in the SAME terminal that you were using in step 0. Confirm that now:

```bash
echo $AWS_PROFILE
```
This command should print your AWS profile name. If it is blank, you are in a new terminal. You don't need to redo step 0: `cd` to the folder you were working in, then set the profile again and log in:

```bash
export AWS_PROFILE="<profilename>"
aws sso login --profile $AWS_PROFILE
```

If a command later says your token has expired, run `aws sso login --profile $AWS_PROFILE` and try again.

1. Copy your files from step 0

`provider.tf` holds your state bucket name, `environment.auto.tfvars` holds your environment name, and `.terraform.lock.hcl` records the provider version that `terraform init` chose in step 0.

```bash
cd ../step1
cp ../step0/provider.tf ../step0/environment.auto.tfvars ../step0/.terraform.lock.hcl .
```

From now on, run Terraform only in this `step1` folder. All the steps share one Terraform state, so running `terraform apply` in an earlier step's folder would remove what the later steps built.

2. Initialize Terraform in this folder

```bash
terraform init
```

Every step uses the same state file in your S3 bucket. That's how Terraform knows, in later steps, what it has already built.

3. Look at the new files

| File | What it does |
|---|---|
| `variables.tf` | Adds `ssh_public_key_path` and `campus_cidr`. Both have defaults, so you don't need to add them to `environment.auto.tfvars`. |
| `network.tf` | Looks up the existing VPC and subnets by name. |
| `ec2_common.tf` | Finds the newest Amazon Linux 2023 image and uploads your SSH public key. |
| `web.tf` | The security group, the data volume, the instance and the volume attachment. |
| `web_user_data.sh.tftpl` | The script the instance runs on first boot: it formats and mounts the data volume, writes a web page to it and installs nginx. |
| `outputs.tf` | Values Terraform prints after `apply`, such as the instance's IP address. |

A few things to notice in `web.tf`:
- The security group allows SSH (port 22) and HTTP (port 80) only from the campus network, `128.233.0.0/16`. The public subnets' network ACL, which the USask AWS team manages, also only allows SSH from campus. The USask VPN does not reach AWS instances.
- The data volume is its own resource. If the instance is ever replaced, the volume and its files stay.
- The instance uses `DefaultEC2InstanceProfile`, a role the landing zone created in your account. You can't create IAM roles yourself.

4. Preview the changes

```bash
terraform plan
```

The last line should read `Plan: 9 to add, 0 to change, 0 to destroy.`

5. Create the resources

```bash
terraform apply
```

Check the plan again and type `yes`. When it finishes, Terraform prints the outputs, for example:

```
ssh_web         = "ssh -i /Users/you/.ssh/tftutorial ec2-user@3.98.x.x"
web_instance_id = "i-0123456789abcdef0"
web_public_ip   = "3.98.x.x"
web_url         = "http://3.98.x.x/"
```

6. Wait for the first-boot script

The instance needs about 3 minutes after `apply` finishes to install nginx.

7. Test the web page (on campus only)

From a computer on the campus network:

```bash
curl $(terraform output -raw web_url)
```

You should see `Hello from the web instance`. You can also open the `web_url` in a browser. Off campus this won't connect. That's expected: in step 2 the load balancer makes the page reachable from anywhere.

8. Log in and look at the data volume (on campus only)

```bash
$(terraform output -raw ssh_web)
```

Answer `yes` the first time ssh asks about the host key. Then, on the instance:

```bash
df -h /data              # the 5 GB volume, mounted at /data
lsblk                    # nvme1n1 is the data volume
cat /data/www/index.html # the page nginx is serving
exit
```

If something doesn't work, the first-boot script's output is in `/var/log/cloud-init-output.log` on the instance.

What this costs: the instance, its public IPv4 address and the volumes come to roughly US$13 per month while they exist.

Stopping here? Run `terraform destroy` in this folder to remove everything you've built so far, then see [the end of step 5](../step5/README.md#when-youre-finished-remove-everything) for deleting the state bucket and SSH key.

Continue on to [step 2](../step2/README.md).
