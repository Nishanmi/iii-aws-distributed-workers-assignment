# iii AWS Distributed Workers Assignment

## 1. Project Overview

This project deploys an `iii` quickstart distributed worker application on AWS using Terraform.

The goal of this assignment was to run a distributed worker setup where:

- One API server runs publicly
- Worker servers run privately
- Workers communicate with the iii engine using private networking
- A public HTTP endpoint triggers the worker chain
- The full infrastructure is created using Terraform
- Services are managed using systemd

The final working API accepted two numbers and returned their sum.

Final tested endpoint:

~~~text
POST http://34.229.243.94:8080/math/add-two-numbers
~~~

Final tested payload:

~~~json
{
  "a": 140,
  "b": 260
}
~~~

Final response:

~~~json
{
  "c": 400
}
~~~

Note: The AWS stack was destroyed after successful testing and screenshots to avoid unnecessary AWS charges.

---

## 2. Architecture

The project uses three EC2 instances:

| Server | Subnet | Purpose |
|---|---|---|
| API VM | Public subnet | Runs iii engine, iii-http, and public API proxy |
| Math Worker VM | Private subnet | Runs Python math worker |
| Caller Worker VM | Private subnet | Runs Node.js/TypeScript caller worker |

High-level request flow:

~~~text
Client
  |
  v
API VM Public IP:8080
  |
  v
socat proxy
  |
  v
iii-http on localhost:3111
  |
  v
Caller Worker
  |
  v
Math Worker
~~~

The API VM is the only instance exposed publicly. The worker VMs are placed in the private subnet and communicate using private IP addresses.

---

## 3. AWS Infrastructure

Terraform provisions the following AWS resources:

- VPC
- Public subnet
- Private subnet
- Internet Gateway
- NAT Gateway
- Route tables
- Security groups
- API EC2 instance
- Math worker EC2 instance
- Caller worker EC2 instance

The NAT Gateway allows private worker VMs to download packages and dependencies while keeping them private.

---

## 4. Technologies Used

- AWS EC2
- AWS VPC
- AWS NAT Gateway
- AWS Security Groups
- Terraform
- Amazon Linux 2023
- iii Engine
- iii HTTP worker
- Python 3.11
- Node.js
- TypeScript
- systemd
- socat

---

## 5. Repository Structure

~~~text
.
├── README.md
├── writeup.md
├── terraform/
│   ├── main.tf
│   ├── vpc.tf
│   ├── ec2.tf
│   ├── security-groups.tf
│   ├── variables.tf
│   ├── outputs.tf
│   └── terraform.tfvars.example
├── systemd/
│   ├── iii-engine.service
│   ├── api-proxy.service
│   ├── math-worker.service
│   └── caller-worker.service
├── scripts/
│   ├── install-api.sh
│   ├── install-math-worker.sh
│   └── install-caller-worker.sh
├── quickstart/
└── screenshots/
~~~

---

## 6. Terraform Deployment Steps

Go to the Terraform directory:

~~~bash
cd terraform
~~~

Create a real variables file from the example:

~~~bash
cp terraform.tfvars.example terraform.tfvars
~~~

Edit values:

~~~bash
vi terraform.tfvars
~~~

Example:

~~~hcl
aws_region    = "us-east-1"
key_name      = "your-key-pair-name"
my_ip         = "YOUR_PUBLIC_IP/32"
instance_type = "t2.micro"

ami_id = "ami-0236922087fa98b6e"
~~~

Run Terraform:

~~~bash
terraform init
terraform fmt
terraform validate
terraform plan
terraform apply
~~~

After apply, Terraform outputs the public and private IPs:

~~~text
api_private_ip
api_public_ip
math_worker_private_ip
caller_worker_private_ip
api_url
~~~

---

## 7. AMI Pinning for Reproducibility

Initially, the Terraform configuration used the latest Amazon Linux 2023 AMI lookup.

That caused a problem because when AWS released a newer AMI, Terraform detected a change like:

~~~text
old AMI -> new AMI
~~~

Since EC2 AMI cannot be changed in-place, Terraform tried to replace the EC2 instances.

To avoid this, the AMI is pinned using:

~~~hcl
ami = var.ami_id
~~~

And the AMI value is stored in:

~~~hcl
ami_id = "ami-0236922087fa98b6e"
~~~

This makes the deployment more reproducible and prevents unexpected instance replacement.

---

## 8. Application Setup

### API VM

The API VM runs:

- iii engine
- iii-http
- socat proxy

The iii engine listens on:

~~~text
0.0.0.0:49134
~~~

The iii HTTP worker listens locally on:

~~~text
127.0.0.1:3111
~~~

Because `iii-http` listens only on localhost, it is not directly reachable from the public internet.

So `socat` is used to expose port `8080` publicly:

~~~text
0.0.0.0:8080 -> 127.0.0.1:3111
~~~

### Math Worker VM

The math worker runs a Python worker.

It connects to the API VM iii engine using:

~~~text
ws://API_PRIVATE_IP:49134
~~~

The math worker handles the math addition function.

### Caller Worker VM

The caller worker runs a Node.js/TypeScript worker.

It receives the HTTP-triggered request and calls the math worker through iii RPC.

The caller worker also needed a small crypto fix because Node.js showed:

~~~text
crypto is not defined
~~~

The fix used Node's built-in `webcrypto` module:

~~~ts
import { webcrypto } from "node:crypto";

if (!globalThis.crypto) {
  globalThis.crypto = webcrypto as Crypto;
}
~~~

---

## 9. Systemd Services

Systemd was used so the services can run in the background and restart automatically.

Service files are stored in the `systemd/` directory:

| File | Purpose |
|---|---|
| `iii-engine.service` | Runs iii engine on API VM |
| `api-proxy.service` | Runs socat proxy from port 8080 to 3111 |
| `math-worker.service` | Runs Python math worker |
| `caller-worker.service` | Runs Node.js caller worker |

Example commands used:

~~~bash
sudo systemctl daemon-reload
sudo systemctl enable iii-engine api-proxy
sudo systemctl start iii-engine
sudo systemctl start api-proxy
~~~

Worker services:

~~~bash
sudo systemctl enable math-worker
sudo systemctl start math-worker

sudo systemctl enable caller-worker
sudo systemctl start caller-worker
~~~

---

## 10. Security Group Design

The security groups were configured so that:

- SSH access is allowed only from my public IP
- Public API access is allowed on port `8080`
- iii engine communication is allowed privately on port `49134`
- Worker VMs are not directly public
- Private VMs access internet through NAT Gateway

This keeps the workers private while still allowing the API VM to expose the application endpoint.

---

## 11. Final API Test

Final public API command:

~~~bash
curl -i -X POST http://34.229.243.94:8080/math/add-two-numbers \
  -H "Content-Type: application/json" \
  -d '{"a":140,"b":260}'
~~~

Successful response:

~~~json
{"c":400}
~~~

This proves that:

1. Public API request reached the API VM
2. socat forwarded the request to iii-http
3. iii-http triggered the caller worker
4. caller worker invoked the math worker
5. math worker returned the correct sum
6. response was returned to the client

---

## 12. Issues Faced and Fixes

### Issue 1: iii-http was not publicly reachable

`iii-http` was listening on:

~~~text
127.0.0.1:3111
~~~

So public requests to port `3111` failed.

Fix:

~~~text
Used socat to expose 0.0.0.0:8080 and forward traffic to 127.0.0.1:3111
~~~

### Issue 2: Python SDK installation

The Python worker needed Python 3.11.

Fix:

~~~bash
python3.11 -m pip install iii-sdk==0.11.0 watchfiles
~~~

### Issue 3: Node.js crypto error

Caller worker failed with:

~~~text
crypto is not defined
~~~

Fix:

~~~ts
import { webcrypto } from "node:crypto";

if (!globalThis.crypto) {
  globalThis.crypto = webcrypto as Crypto;
}
~~~

### Issue 4: AMI caused forced replacement

Using latest AMI lookup caused Terraform to replace instances when AWS published a newer AMI.

Fix:

~~~text
Pinned AMI using ami_id variable
~~~

---

## 13. Screenshots

### AWS Infrastructure

![AWS Infrastructure 1](screenshots/Screenshot%202026-05-23%20133846.png)

![AWS Infrastructure 2](screenshots/Screenshot%202026-05-23%20133903.png)

![AWS Infrastructure 3](screenshots/Screenshot%202026-05-23%20133936.png)

![AWS Infrastructure 4](screenshots/Screenshot%202026-05-23%20133946.png)

![AWS Infrastructure 5](screenshots/Screenshot%202026-05-23%20134014.png)

![AWS Infrastructure 6](screenshots/Screenshot%202026-05-23%20134034.png)

![AWS Infrastructure 7](screenshots/Screenshot%202026-05-23%20134106.png)

![AWS Infrastructure 8](screenshots/Screenshot%202026-05-23%20134147.png)

![AWS Infrastructure 9](screenshots/Screenshot%202026-05-23%20134207.png)

![AWS Infrastructure 10](screenshots/Screenshot%202026-05-23%20134225.png)

### Terraform and Server Setup

![Terraform Setup 1](screenshots/Screenshot%202026-05-23%20134238.png)

![Terraform Setup 2](screenshots/Screenshot%202026-05-23%20134250.png)

![Terraform Setup 3](screenshots/Screenshot%202026-05-23%20134318.png)

![Server Setup 1](screenshots/Screenshot%202026-05-23%20134533.png)

![Server Setup 2](screenshots/Screenshot%202026-05-23%20134644.png)

![Server Setup 3](screenshots/Screenshot%202026-05-23%20134821.png)

### Worker Testing

![Worker Test 1](screenshots/Screenshot%202026-05-23%20135424.png)

![Worker Test 2](screenshots/Screenshot%202026-05-23%20135445.png)

![Worker Test 3](screenshots/Screenshot%202026-05-23%20135612.png)

![Worker Test 4](screenshots/Screenshot%202026-05-23%20135845.png)

![Worker Test 5](screenshots/Screenshot%202026-05-23%20135909.png)

![Worker Test 6](screenshots/Screenshot%202026-05-23%20140058.png)

![Worker Test 7](screenshots/Screenshot%202026-05-23%20140120.png)

![Worker Test 8](screenshots/Screenshot%202026-05-23%20140335.png)

![Worker Test 9](screenshots/Screenshot%202026-05-23%20140601.png)

![Worker Test 10](screenshots/Screenshot%202026-05-23%20140632.png)

![Worker Test 11](screenshots/Screenshot%202026-05-23%20140822.png)

![Worker Test 12](screenshots/Screenshot%202026-05-23%20140853.png)

### Systemd Services and Final Proof

![Systemd Service 1](screenshots/Screenshot%202026-05-23%20141838.png)

![Systemd Service 2](screenshots/Screenshot%202026-05-23%20141928.png)

![Systemd Service 3](screenshots/Screenshot%202026-05-23%20142000.png)

![Final API Proof 1](screenshots/Screenshot%202026-05-23%20142121.png)

![Final API Proof 2](screenshots/Screenshot%202026-05-23%20142142.png)

---

## 14. Cleanup

After successful testing, the AWS stack was destroyed to avoid charges:

~~~bash
terraform destroy
~~~

Then local sensitive/runtime files were removed before pushing to GitHub:

~~~bash
rm -f terraform/terraform.tfstate terraform/terraform.tfstate.backup terraform/terraform.tfvars
~~~

The repository keeps only:

- Terraform source code
- Example variable file
- systemd service files
- helper scripts
- screenshots
- README and writeup

---

## 15. Final Result

The assignment was completed successfully.

The final public API returned:

~~~json
{"c":400}
~~~

for the input:

~~~json
{
  "a": 140,
  "b": 260
}
~~~

