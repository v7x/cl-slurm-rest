# Slurm agent identities (proposal)

Deferred. The operator owns configuration and deployment. Use this note to
plan a future rollout, not as authorization to change access.

Use one `slurm.sexp` with three named `:profiles` pointing at the same mTLS
gateway. Map each client certificate to a distinct Slurm user at the gateway.
The names below are examples.

| Profile | Slurm user | Enforce on the server |
| --- | --- | --- |
| `:observer` (default) | `al-observer` | Allow only approved monitoring requests at the gateway. |
| `:worker` | `al-worker` | Allow ordinary job submission and management of its own jobs. Bound resources through associations and QoS. |
| `:admin` | `al-admin` | Reserve administrative access for explicitly approved maintenance. |

Treat job submission as code execution under the worker's Unix identity.
Ensure the same UID and groups resolve on the head node and compute nodes.
Limit access to shared files accordingly.

The profile selects a connection. The Lode mode expresses intent. Neither
isolates credentials readable by the same process. Keep the admin key out of
the routine agent process and worker jobs. Use a separate, operator-launched
process for maintenance. For strict monitoring-only sessions, expose only
the observer key.

Before rollout, verify certificate mappings and allowed operations in a test
environment. Check that the observer cannot submit jobs and the worker cannot
change admin levels. See [connection settings](README.org#configure-connections)
and [Slurm user permissions](https://slurm.schedmd.com/user_permissions.html).
