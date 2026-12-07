![MariaDB](https://mariadb.com/wp-content/uploads/2019/11/mariadb-logo_blue-transparent.png)

### MariaDB Enterprise Cluster / ColumnStore Engine / MaxScale Proxy

## Summary
MariaDB ColumnStore is a columnar storage engine that utilizes a massively parallel distributed data architecture. It was built by porting InfiniDB to MariaDB and has been released under the GPL license.

MariaDB ColumnStore is designed for big data scaling to process petabytes of data, linear scalability and exceptional performance with real-time response to analytical queries. It leverages the I/O benefits of columnar storage, compression, just-in-time projection, and horizontal and vertical partitioning to deliver tremendous performance when analyzing large data sets.

This is a [Terraform](https://www.terraform.io/) and [Ansible](https://www.ansible.com/) project to provision a **high availability** [MariaDB ColumnStore](https://mariadb.com/docs/features/mariadb-enterprise-columnstore/#mariadb-enterprise-columnstore) deployment on [Amazon Web Services](https://aws.amazon.com/). This automation project will create the following system:

*   **MariaDB ColumnStore** nodes (`mcs1`, `mcs2`, ... — 3 by default, `num_columnstore_nodes`)
*   **MaxScale** nodes for high availability (`mx1`, `mx2`, ... — 2 by default, `num_maxscale_instances`)
*   ColumnStore data storage, one of:
    *   1 **S3** bucket for object storage (default, `use_s3 = true`)
    *   1 internal **EFS** volume (`use_s3 = false`)
*   Optional: a developer **shared EFS** volume for syncing source code between your dev host and the cluster nodes (`create_shared_efs`). It is not used for ColumnStore data.
*   Optional: **Sentry** integration for CMAPI (`sentry_dsn`)

## Prerequisites:

*   [Amazon Web Services (AWS) Account](https://aws.amazon.com/) (access keys or an AWS SSO profile)
*   [Install Terraform](https://developer.hashicorp.com/terraform/install)
*   [Install Ansible](https://docs.ansible.com/ansible/latest/installation_guide/intro_installation.html)
*   `jq`
*   [MariaDB Enterprise Token](https://customers.mariadb.com/downloads/token/)

The AWS CLI is installed by `kickstart.sh` if it is missing.

## Instructions:

Open a terminal window and clone the repository:

1.  `git clone https://github.com/mariadb-corporation/columnstore-ansible-aws.git`
2.  `cd columnstore-ansible-aws`
3.  `./kickstart.sh` This interactive script fills in the Terraform variables and writes them to `terraform.tfvars`. It walks you through:
    *   AWS credentials / profile (including SSO login)
    *   Linux distribution (AMI) and deployment prefix
    *   MariaDB Server / ColumnStore version (see [Custom versions and CI builds](#custom-versions-and-ci-builds))
    *   EC2 key pair (existing or newly created)
    *   Optional developer shared EFS
    *   MariaDB Enterprise token
    *   S3 or internal EFS for ColumnStore data
    *   VPC, subnet and security group
    *   Number of ColumnStore and MaxScale nodes, instance sizes, root volume size
    *   Random passwords for any credentials that are not set

    At the end it offers to run `./deploy.sh` for you.
4.  You can manually edit `terraform.tfvars` to change any variable that `kickstart.sh` did not ask about. See `variables.tf` and `.tfvars.sample` for descriptions and defaults.
5.  `./deploy.sh` runs `terraform init`, `plan` and `apply`, then `ansible-playbook provision.yml`, and finally prints the public addresses of the ColumnStore and MaxScale nodes. **If Terraform already manages resources, `deploy.sh` DESTROYS them first and creates a new cluster.**

When the playbook completes, it creates `connect.sh` in the project directory. Use it to reach the nodes by name:

```
./connect.sh                      # list available hosts
./connect.sh mcs1                 # ssh into a node
./connect.sh mcs1 <command>       # run a command on a node
./connect.sh mcs1 -c <remote_path> <local_path>   # copy a file from the node via scp
```

Further information can be found on our [official deployment guide](https://mariadb.com/docs/deploy/enterprise-multi-columnstore/).

## Custom versions and CI builds

By default ColumnStore is installed from the MariaDB Enterprise repository, using `mariadb_version` (default `11.4`) and `maxscale_version` (default `latest`).

To install a specific version, set `cs_package_manager_custom_version`. It is passed to [`cs_package_manager.sh`](https://github.com/mariadb-corporation/mariadb-columnstore-engine/blob/stable-23.10/cmapi/scripts/cs_package_manager.sh) `install`:

*   Enterprise release: `enterprise 10.6.12-8`
*   CI/dev build: `dev stable-23.10 cron/1443` (`dev <branch> <build>`)

CI builds also need:

*   `dev_drone_key`: the key used to access CI build packages.
*   `cs_package_manager_dev_product`: the server product path inside the CI build, e.g. `10.6-enterprise` (default), `11.4-enterprise` or `11.8-enterprise`.

`kickstart.sh` asks for both when you enter a `dev ...` version.

## Supported distributions

`kickstart.sh` offers these AMIs (region `us-west-2`):

AMI OS|AMI ID|
---|---|
Ubuntu 24.04|ami-05f991c49d264708f|
Ubuntu 22.04|ami-0ec1bf4a8f92e7bd1|
Ubuntu 20.04|ami-01f99b4d609a9f41e|
Rocky 9|ami-0adebe3adcec1fa34|
Rocky 8|ami-0f74cc83310468775|
Debian 12|ami-03420506796dd6873|

## Possible Problems
* If you get an error like `Failed to update apt cache: E:Failed to fetch https://dlm.mariadb.com/repo/<token>/<rest_of_url>  403  Forbidden` when provisioning, you'll have to follow that link and accept the terms and conditions, then re-run `deploy.sh`.

## MCS Command-line Instructions

From any ColumnStore node (`mcs help-all` shows every command):

##### Set API Key:

```mcs set api-key --key <api_key>```

###### Get Status:

```mcs status```

###### Start Cluster:

```mcs start```

###### Stop Cluster:

```mcs stop```

###### Restart Cluster:

```mcs restart```

###### Add Node:

```mcs node add --node <node>```

###### Remove Node:

```mcs node remove --node <node>```

###### Mode Set Read Only:

```mcs set mode --mode readonly```

###### Mode Set Read/Write:

```mcs set mode --mode readwrite```


## REST-API Instructions

##### Format of url endpoints for REST API:

```perl
https://{server}:{port}/cmapi/{version}/{route}/{command}
```

##### Examples urls for available endpoints:

*   `https://127.0.0.1:8640/cmapi/0.4.0/cluster/status`
*   `https://127.0.0.1:8640/cmapi/0.4.0/cluster/start`
*   `https://127.0.0.1:8640/cmapi/0.4.0/cluster/shutdown`
*   `https://127.0.0.1:8640/cmapi/0.4.0/cluster/node`
*   `https://127.0.0.1:8640/cmapi/0.4.0/cluster/mode-set`

##### Request Headers Needed:

*   'x-api-key': 'somekey123'
*   'Content-Type': 'application/json'

<sub>**Note:** x-api-key can be set to any value of your choice during the first call to the server. Subsequent connections will require this same key</sub>

##### Examples using curl:

###### Get Status:
```
$ curl -s https://127.0.0.1:8640/cmapi/0.4.0/cluster/status --header 'Content-Type:application/json' --header 'x-api-key:somekey123' -k | jq .
```
###### Start Cluster:
```
$ curl -s -X PUT https://127.0.0.1:8640/cmapi/0.4.0/cluster/start --header 'Content-Type:application/json' --header 'x-api-key:somekey123' --data '{"timeout":20}' -k | jq .
```
###### Stop Cluster:
```
$ curl -s -X PUT https://127.0.0.1:8640/cmapi/0.4.0/cluster/shutdown --header 'Content-Type:application/json' --header 'x-api-key:somekey123' --data '{"timeout":20}' -k | jq .
```
###### Add Node:
```
$ curl -s -X PUT https://127.0.0.1:8640/cmapi/0.4.0/cluster/node --header 'Content-Type:application/json' --header 'x-api-key:somekey123' --data '{"timeout":20, "node": "<replace_with_desired_hostname>"}' -k | jq .
```
###### Remove Node:
```
$ curl -s -X DELETE https://127.0.0.1:8640/cmapi/0.4.0/cluster/node --header 'Content-Type:application/json' --header 'x-api-key:somekey123' --data '{"timeout":20, "node": "<replace_with_desired_hostname>"}' -k | jq .
```

###### Mode Set:
```
$ curl -s -X PUT https://127.0.0.1:8640/cmapi/0.4.0/cluster/mode-set --header 'Content-Type:application/json' --header 'x-api-key:somekey123' --data '{"timeout":20, "mode": "readwrite"}' -k | jq .
```