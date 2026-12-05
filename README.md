# cloud_lab
cloud lab while I wait for more disc space for home lab. want to gain deeper understanding of terraform and ansible.


cloud_lab

I built this to teach myself infrastructure as code. Running two commands spins up a small web server in Oracle Cloud and sets it up, and one more command tears it all down. I can rebuild it the same way as many times as I want.

What it builds
A private network in Oracle Cloud, with a subnet, a route out to the internet, and firewall rules that only allow SSH (port 22) and web traffic (port 80)
One small Ubuntu server on Oracle's Always Free tier, so it costs nothing to run
nginx on that server, showing a simple page that says it was built with Terraform and configured with Ansible
How it works

There are two tools, and each one has its own job.

Terraform builds the infrastructure. main.tf describes the network and the server. When I run terraform apply, Terraform talks to Oracle and creates whatever is missing. terraform destroy deletes all of it.

Ansible sets up what's inside the server. Once the server exists, Ansible logs into it over SSH and works through the steps in site.yml. It installs nginx, adds the web page, opens port 80 in the server's own firewall, and saves that setting so it survives a reboot.

I run everything from a GitHub Codespace, which is basically a Linux computer in the browser. The server itself is disposable. The code is what matters.

Files
File	What it does
main.tf	Describes the network, firewall rules and server for Terraform
terraform.tfvars	Holds my Oracle account ID (kept out of GitHub)
site.yml	The list of setup steps Ansible runs on the server
inventory.ini	Tells Ansible the server's IP address and which SSH key to use
ansible.cfg	Points Ansible at the inventory file
Running it

You'll need an Oracle Cloud account set up with the OCI CLI (oci setup config) and an SSH key at ~/.ssh/oci_lab.

bash
# Build the network and server
terraform init
terraform apply

# Tell Ansible the server's new IP
cat > inventory.ini <<EOF
[web]
$(terraform output -raw public_ip) ansible_user=ubuntu ansible_ssh_private_key_file=~/.ssh/oci_lab
EOF

# Give the server a minute or two to boot, then set it up
ansible all -m ping
ansible-playbook site.yml

# Get the link to the page
echo http://$(terraform output -raw public_ip)

When I'm done, I tear it down:

bash
terraform destroy
Things I ran into
The server rejected my SSH key. I made a new key after the server already existed, so the server still had the old one. Rebuilding just the server with terraform apply -replace=oci_core_instance.web fixed it.
Ansible ignored my config file. Codespaces makes the project folder writable by everyone, and Ansible won't trust a config file in a folder like that. chmod 755 on the folder fixed it.
The page wouldn't load even though the server was fine. My browser (Brave) kept switching to https, and the server only serves http. Running curl from the terminal showed the server was working, which pointed me at the browser.
Oracle's Ubuntu images block port 80 inside the server, even when the cloud firewall allows it. That's why the playbook opens it.