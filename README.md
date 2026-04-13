# basic-aws-ec2

Terraform configuration for a single medium-sized EC2 instance inside a dedicated VPC. The instance is reachable via:

- **SSH** — only from your configured IP range and the AWS EC2 Instance Connect service (the browser-based SSH client in the AWS console).
- **AWS Systems Manager Session Manager** — browser-based shell from the AWS console, no inbound ports required.

---

## 1. Prerequisites

- [Terraform](https://developer.hashicorp.com/terraform/downloads) >= 1.5
- [AWS CLI v2](https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html)
- An AWS account with permission to create VPC, EC2, and IAM resources
- (Optional, for SSM from your laptop) the [Session Manager plugin](https://docs.aws.amazon.com/systems-manager/latest/userguide/session-manager-working-with-install-plugin.html)

Configure AWS credentials so Terraform can authenticate:

```bash
aws configure                 # interactive, writes ~/.aws/credentials
# or
export AWS_PROFILE=my-profile
export AWS_REGION=us-east-1
```

Verify:

```bash
aws sts get-caller-identity
```

---

## 2. Configuring Terraform

1. Copy the example variables file:

    ```bash
    cp terraform.tfvars.example terraform.tfvars
    ```

2. Edit `terraform.tfvars` and set at least `allowed_ssh_cidr` to **your** public IP in CIDR form. Find it with:

    ```bash
    curl -s https://checkip.amazonaws.com
    ```

    Then:

    ```hcl
    aws_region       = "us-east-1"
    project_name     = "basic-ec2"
    allowed_ssh_cidr = "203.0.113.10/32"   # replace with your IP/32
    instance_type    = "t3.medium"
    ```

    Other variables (`vpc_cidr`, `public_subnet_cidr`, `availability_zone`, `root_volume_size`, `tags`) are defined in `variables.tf` and can be overridden in the same file.

3. Initialize, review, and apply:

    ```bash
    terraform init
    terraform plan
    terraform apply
    ```

4. Note the outputs — you'll need `instance_id` for SSM and `instance_public_ip` for SSH:

    ```bash
    terraform output
    ```

To tear everything down later: `terraform destroy`.

---

## 3. Logging into the EC2 instance

You have three options. **Option A (SSM) is recommended** — no key pair, no inbound SSH, works from anywhere.

### Option A — Session Manager (AWS console)

1. Open the AWS console → **EC2** → **Instances**.
2. Select the instance named `<project_name>-instance`.
3. Click **Connect** → tab **Session Manager** → **Connect**.
4. A browser shell opens as the `ssm-user`. Run `sudo su - ec2-user` if you want the default user.

### Option A (alternative) — Session Manager from your terminal

```bash
aws ssm start-session --target "$(terraform output -raw instance_id)"
```

### Option B — EC2 Instance Connect (AWS console)

1. AWS console → **EC2** → **Instances** → select the instance.
2. Click **Connect** → tab **EC2 Instance Connect** → **Connect**.
3. A browser terminal opens as `ec2-user`. This path uses temporary SSH keys pushed by AWS; the security group already allows the EC2 Instance Connect service prefix list.

### Option C — Direct SSH from your machine

Only works from the IP you set in `allowed_ssh_cidr`. Requires you to attach a key pair — this config does **not** create one by default, so either:

- Use Option A or B above (no key needed), **or**
- Add `key_name = "your-existing-keypair"` to `aws_instance.main` in `main.tf`, re-apply, then:

    ```bash
    ssh -i ~/.ssh/your-key.pem ec2-user@"$(terraform output -raw instance_public_ip)"
    ```

---

## 4. Running the init script

The repo ships with `scripts/init.sh`, which installs Python 3, pip, and common libraries (`requests`, `boto3`, `numpy`, `pandas`, `pyyaml`) on Amazon Linux 2023.

### Via Session Manager (no file transfer needed)

Once connected via Session Manager or EC2 Instance Connect:

```bash
curl -fsSL https://raw.githubusercontent.com/<your-fork>/scripts/init.sh -o /tmp/init.sh
# or paste the script contents into /tmp/init.sh with a heredoc
chmod +x /tmp/init.sh
/tmp/init.sh
```

### Via SSM run-command (no login at all)

From your laptop, push and execute the script in one shot:

```bash
aws ssm send-command \
  --instance-ids "$(terraform output -raw instance_id)" \
  --document-name "AWS-RunShellScript" \
  --comment "bootstrap python" \
  --parameters commands="$(cat scripts/init.sh)" \
  --output text
```

### Via SCP + SSH (Option C only)

```bash
IP=$(terraform output -raw instance_public_ip)
scp -i ~/.ssh/your-key.pem scripts/init.sh ec2-user@"$IP":/tmp/init.sh
ssh -i ~/.ssh/your-key.pem ec2-user@"$IP" 'chmod +x /tmp/init.sh && /tmp/init.sh'
```

### Verify

```bash
python3 --version
pip3 show boto3 | head -n 2
```

---

## 5. File layout

```
.
├── README.md
├── main.tf                    # VPC, subnet, IGW, SG, IAM, EC2
├── variables.tf               # input variables
├── outputs.tf                 # instance_id, public_ip, vpc_id, sg_id
├── providers.tf               # AWS provider + default tags
├── terraform.tfvars.example   # copy to terraform.tfvars and edit
└── scripts/
    └── init.sh                # Python bootstrap script
```
