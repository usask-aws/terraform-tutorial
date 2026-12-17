# Step 0: Setup

In this first step you install the tools, sign in to AWS, create an S3 bucket to hold the Terraform state, and initialize Terraform. Run all commands from this `step0` folder.

If you want to run Terraform within Ubuntu on Windows (WSL) then follow the instructions in the [ansible-ec2-al2023](https://github.com/usask-rc/ansible-ec2-al2023) repo up to step 13 (fix ssh key private permissions) first and then come back to these instructions.

1. Download and install the needed tools:

Terraform (version 1.11 or later): https://developer.hashicorp.com/terraform/install

AWS CLI: https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html

Git: https://git-scm.com/downloads (already installed on most Mac and Linux computers)

Then get a copy of this tutorial and go to its `step0` folder:

```bash
git clone https://github.com/usask-aws/terraform-tutorial.git
cd terraform-tutorial/step0
```

2. Configure SSO

You will need to choose a meaningful AWS profile name. If your account is named "rp-my-research" then an easy profile name would be `myresearch`, for example.

Set the profile name:
```bash
export AWS_PROFILE="<profilename>"
```

Now configure the profile:
```
aws configure sso --profile $AWS_PROFILE
```

Answer the prompts like this:

| Prompt | Answer |
|---|---|
| SSO session name | your profile name |
| SSO start URL | `https://usask.awsapps.com/start/#` |
| SSO region | `ca-central-1` |
| SSO registration scopes | press Enter to keep `sso:account:access` |

A browser window opens: sign in with your USask account and allow access. Back in the terminal, choose your research account and your role if you are asked to, then:

| Prompt | Answer |
|---|---|
| Default client Region | `ca-central-1` |
| CLI default output format | `json` |

3. Log in to AWS CLI

Now log in:
```bash
aws sso login --profile $AWS_PROFILE
```

4. Choose an S3 bucket name

The bucket is created in your account regional namespace, so only your AWS account can ever use its name. The name must end with your 12-digit AWS account ID, the region, and `-an`. These commands look up your account ID and build the name:

```bash
export AWS_ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
export BUCKETNAME="tfstate-tftutorial-${AWS_ACCOUNT_ID}-ca-central-1-an"
echo $BUCKETNAME
```

5. Create an S3 bucket to store the terraform state

If you omit the `--create-bucket-configuration` argument you will get an error "The unspecified location constraint is incompatible for the region specific endpoint this request was sent to."  This argument is required to create a bucket that is constrained to the `ca-central-1` region. If the AWS CLI does not recognize `--bucket-namespace`, update the AWS CLI to the latest version.

Versioning keeps earlier copies of the Terraform state file, so you can recover it if it is ever overwritten or deleted.

```bash
aws s3api create-bucket --bucket "$BUCKETNAME" \
  --bucket-namespace account-regional \
  --region ca-central-1 \
  --create-bucket-configuration LocationConstraint=ca-central-1

aws s3api put-bucket-versioning --bucket "$BUCKETNAME" \
  --region ca-central-1 \
  --versioning-configuration Status=Enabled
```

6. Put the S3 bucket name in the provider file

Copy the example file:
```bash
cp provider.tf.example provider.tf
```

Edit the file `provider.tf` and replace the value for backend s3 -> bucket with your bucket name, the value shown by `echo $BUCKETNAME` in step 4. For example, for account `123456789012`:

```
    bucket       = "tfstate-tftutorial-123456789012-ca-central-1-an"
```

Sadly, Terraform does not allow variables in the backend block, so the name must be typed in here.

7. Create an ed25519 key for your instance

You will use this key in a later step, when you create the instance. The `-f` option saves it as `~/.ssh/tftutorial`.  You should end up with two files `~/.ssh/tftutorial` and `~/.ssh/tftutorial.pub`.  Ed25519 keys are short, fast and secure, and every current version of ssh and EC2 supports them.

```
ssh-keygen -t ed25519 -f ~/.ssh/tftutorial -C "your.email@example.com"
```

8. Populate variables for your environment

Copy the example file:
```bash
cp environment.auto.tfvars.example environment.auto.tfvars
```

Edit the file `environment.auto.tfvars` and set `environment_name` to a short name for this environment, or keep the default. Use 2 to 20 lowercase letters, digits and hyphens, starting with a letter: Terraform uses it in resource names, and from step 1 on it rejects anything else. The variable itself is declared in `variables.tf`.

9. Initialize Terraform

This downloads the AWS provider and connects Terraform to the state bucket you created in step 5.

```
terraform init
```

Continue on to [step 1](../step1/README.md).
