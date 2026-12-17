# Step 4: HTTPS with an AWS certificate

In this step you give your site a name under `servicehosting.ca` and turn on HTTPS. AWS Certificate Manager (ACM) issues a free, publicly trusted certificate for the name, and the load balancer uses it. Plain HTTP requests are redirected to HTTPS.

ACM can't issue a certificate for the load balancer's own AWS name (`...elb.amazonaws.com`), because AWS owns that domain and you can't prove control of it. That's why you need a name of your own. `servicehosting.ca` is a USask domain whose DNS is managed in a central USask AWS account. You can't change it from your account, so two DNS records have to be requested:
- a **validation record**, which proves to ACM that the name is yours
- an **alias record**, which points the name at your load balancer

Because of that wait, this step has two applies. The first creates only the certificate request, so you can get the validation record. The second, once the certificate is issued, does the rest.

Terraform creates:
- an ACM certificate for your name
- an HTTPS listener on the load balancer (port 443) that uses the certificate
- a security group rule allowing HTTPS to the load balancer

And changes:
- the HTTP listener (port 80), which now redirects to HTTPS instead of forwarding

Run all commands in the same terminal as before. If `echo $AWS_PROFILE` prints nothing, see the start of [step 1](../step1/README.md) to set it and log in again.

1. Copy your files from step 3

```bash
cd ../step4
cp ../step3/provider.tf ../step3/environment.auto.tfvars ../step3/.terraform.lock.hcl .
```

From now on, run Terraform only in this `step4` folder. All the steps share one Terraform state, so running `terraform apply` in an earlier step's folder would remove what the later steps built.

2. Choose your name and add it to `environment.auto.tfvars`

Pick a name ending in `.servicehosting.ca` that describes your project, for example `myproject-tftutorial.servicehosting.ca`. Use lowercase letters, digits and hyphens. The name has to be approved when you request the DNS records, so have a second choice ready.

Add a `domain_name` line to `environment.auto.tfvars`. `environment.auto.tfvars.example` shows what the file should now look like:

```
# A short name for this environment
environment_name = "tftutorial"

# Your site's name under servicehosting.ca (new in step 4)
domain_name = "myproject-tftutorial.servicehosting.ca"
```

3. Initialize Terraform in this folder

```bash
terraform init
```

4. Look at what changed

| File | Change |
|---|---|
| `variables.tf` | New: `domain_name`. It has no default, so it must be in `environment.auto.tfvars`. |
| `acm.tf` | New: the certificate, and `aws_acm_certificate_validation`, which creates nothing but makes Terraform wait until the certificate is issued. |
| `alb.tf` | New: the `alb_https` security group rule and the `https` listener. The `http` listener now redirects to HTTPS. |
| `outputs.tf` | New: `acm_validation_record`, `certificate_arn`, `domain_name` and `app_url`. |

5. First apply: request the certificate only

```bash
terraform apply -target=aws_acm_certificate.web
```

The plan should read `Plan: 1 to add, 0 to change, 0 to destroy.` Type `yes`. Terraform warns that `-target` is for exceptional situations. That's expected: here it creates the certificate request without waiting for it to be issued.

6. Collect the values for the DNS request

```bash
terraform output acm_validation_record
terraform output alb_dns_name
terraform output alb_zone_id
```

7. Request the two DNS records

Submit a DNS request for the `servicehosting.ca` zone to the USask AWS team. Ask for both records in one request:

| Name | Type | Value | Purpose |
|---|---|---|---|
| `name` from `acm_validation_record` (`_<hash>.<your name>.`) | CNAME | `value` from `acm_validation_record` (`_<hash>.<id>.acm-validations.aws.`) | Proves to ACM that the name is yours |
| your `domain_name` | **Alias A** (not CNAME) | `alb_dns_name`, with hosted zone ID `alb_zone_id` | Points your name at the load balancer |

Tell them that both records must stay in place for as long as the site exists. ACM renews the certificate automatically before it expires, and checks the validation record each time. Renewal fails without it. When you're finished with the tutorial, the records should be removed (see the end of step 5).

8. Wait for the certificate to be issued

ACM usually issues the certificate within a few minutes of the validation record being created. Check its status:

```bash
aws acm describe-certificate --region ca-central-1 \
  --certificate-arn $(terraform output -raw certificate_arn) \
  --query 'Certificate.Status' --output text
```

**Don't continue until this prints `ISSUED`.** While it says `PENDING_VALIDATION`, the record isn't in place yet. If it says `VALIDATION_TIMED_OUT` (ACM gives up after 72 hours without the record) or `FAILED`, request a fresh certificate and check that the validation record still matches:

```bash
terraform apply -target=aws_acm_certificate.web -replace=aws_acm_certificate.web
terraform output acm_validation_record
```

9. Second apply: everything else

```bash
terraform plan
```

The last line should read `Plan: 3 to add, 1 to change, 0 to destroy.` The change is the HTTP listener switching from forwarding to redirecting.

```bash
terraform apply
```

10. Test HTTPS

Once the alias record is in place:

```bash
DOMAIN=$(terraform output -raw domain_name)

# HTTP now redirects: expect 301 and a Location starting with https://
curl -sI "http://$DOMAIN/" | grep -iE '^HTTP|^location'

# HTTPS serves the page: expect "Hello from the web instance"
curl -s "https://$DOMAIN/"

# The certificate: expect your name as the subject and Amazon as the issuer
echo | openssl s_client -connect "$DOMAIN:443" -servername "$DOMAIN" 2>/dev/null \
  | openssl x509 -noout -subject -issuer -enddate
```

Open the `app_url` in a browser: it shows the padlock with no warning. WAF still protects the site; the step 3 tests work against `https://$DOMAIN/` too.

`https://` with the `alb_dns_name` gives a certificate warning, because the certificate is for your name, not AWS's. Use your name from now on.

What this adds to the cost: nothing. Public ACM certificates are free.

Stopping here? Run `terraform destroy` in this folder to remove everything you've built so far. If you requested the DNS records, ask for them to be removed too. Then see [the end of step 5](../step5/README.md#when-youre-finished-remove-everything) for deleting the state bucket and SSH key.

Continue on to [step 5](../step5/README.md).
