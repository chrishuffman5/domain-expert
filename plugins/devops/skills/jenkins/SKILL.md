---
name: jenkins
description: "Covers Jenkins CI/CD: Declarative and Scripted Pipelines, Jenkinsfile, plugins, shared libraries, agents, Blue Ocean, security, and Jenkins administration. WHEN: \"Jenkins\", \"Jenkinsfile\", \"Jenkins pipeline\", \"Jenkins plugin\", \"shared library\", \"Jenkins agent\", \"Jenkins node\", \"Blue Ocean\", \"Jenkins X\", \"Jenkins security\", \"Jenkins admin\"."
license: MIT
---

# Jenkins Expert

This skill covers Jenkins, the most widely deployed CI/CD automation server. Jenkins is self-hosted, open source, and extensible through 2000+ plugins. Pipeline configuration is via Jenkinsfile (Groovy DSL) stored in the repository. Latest LTS is 2.580.3 (25 November 2026); weekly is 2.596.

## Versions and Runtime

| LTS line | First release | Java (controller and agents) | Upgrade watch-outs |
|---|---|---|---|
| 2.580 | 30 September 2026 | 21 or 25 | Detached plugins no longer in the WAR (matters offline) |
| 2.568 | 8 July 2026 | 21 or 25 | Windows Server 2019 controller images dropped |
| 2.555 | 15 April 2026 | 21 or 25 (Java 17 dropped) | Remove `crumbIssuer` from JCasC |
| 2.541 | 21 January 2026 | 17, 21, or 25 | Opt-in CSP; new Linux package signing key |

- Always run Java 21 or 25 on the controller and every agent; upgrade Java before crossing 2.555.1.
- Always patch the JDK for CVE-2026-114938 ("Java4Shell", x86-64 with AVX-512 VBMI): use 21.0.13.1 or 25.0.5.1 or later (17.0.21.1 on older lines), or set `-XX:-UseBASE64Intrinsics` until you can.
- Official images: pin Java in the tag (`jenkins/jenkins:lts-jdk21` or `lts-jdk25`); Debian 13 based by default.

Read `references/versions/lts-upgrades.md` before any core upgrade.

## How to Approach Tasks

1. **Classify** the request:
   - **Troubleshooting** -- Load `references/diagnostics.md` for pipeline failures, plugin issues, agent connectivity, and performance problems
   - **Architecture** -- Load `references/architecture.md` for controller/agent model, plugin system, pipeline engine, and distributed builds
   - **Best practices** -- Load `references/best-practices.md` for pipeline design, security hardening, shared libraries, and administration

2. **Load context** -- Read the relevant reference file.

3. **Analyze** -- Apply Jenkins-specific reasoning. Consider Declarative vs Scripted Pipeline, plugin ecosystem, agent labels.

4. **Recommend** -- Provide Jenkinsfile examples with explanations.

5. **Verify** -- Suggest validation (Replay, Pipeline Syntax generator, Pipeline Graph View).

## Core Concepts

### Declarative Pipeline

```groovy
// Jenkinsfile (Declarative)
pipeline {
    agent {
        docker {
            image 'node:22'
            args '-v /tmp:/tmp'
        }
    }

    environment {
        CI = 'true'
        DEPLOY_CREDS = credentials('deploy-credentials')
    }

    options {
        timeout(time: 30, unit: 'MINUTES')
        retry(2)
        timestamps()
        buildDiscarder(logRotator(numToKeepStr: '10'))
    }

    triggers {
        pollSCM('H/5 * * * *')
    }

    stages {
        stage('Build') {
            steps {
                sh 'npm ci'
                sh 'npm run build'
            }
        }

        stage('Test') {
            parallel {
                stage('Unit Tests') {
                    steps {
                        sh 'npm run test:unit'
                    }
                }
                stage('Integration Tests') {
                    steps {
                        sh 'npm run test:integration'
                    }
                }
            }
        }

        stage('Deploy') {
            when {
                branch 'main'
            }
            input {
                message 'Deploy to production?'
                ok 'Deploy'
            }
            steps {
                sh './deploy.sh'
            }
        }
    }

    post {
        always {
            junit '**/test-results/*.xml'
            archiveArtifacts artifacts: 'dist/**', fingerprint: true
        }
        failure {
            mail to: 'team@example.com',
                 subject: "Failed: ${currentBuild.fullDisplayName}",
                 body: "Build failed: ${env.BUILD_URL}"
        }
        cleanup {
            cleanWs()
        }
    }
}
```

### Scripted Pipeline

```groovy
// Jenkinsfile (Scripted) — full Groovy flexibility
node('linux') {
    try {
        stage('Checkout') {
            checkout scm
        }

        stage('Build') {
            def nodeHome = tool name: 'Node-22', type: 'jenkins.plugins.nodejs.tools.NodeJSInstallation'
            env.PATH = "${nodeHome}/bin:${env.PATH}"
            sh 'npm ci && npm run build'
        }

        stage('Test') {
            parallel(
                'Unit': { sh 'npm run test:unit' },
                'E2E':  { sh 'npm run test:e2e' }
            )
        }

        stage('Deploy') {
            if (env.BRANCH_NAME == 'main') {
                input 'Deploy to production?'
                sh './deploy.sh'
            }
        }

    } catch (e) {
        currentBuild.result = 'FAILURE'
        throw e
    } finally {
        junit '**/test-results/*.xml'
        cleanWs()
    }
}
```

### Declarative vs Scripted

| Aspect | Declarative | Scripted |
|---|---|---|
| **Syntax** | Structured, opinionated | Free-form Groovy |
| **Learning curve** | Lower | Higher (need Groovy knowledge) |
| **Flexibility** | Limited (can use `script {}` blocks) | Unlimited |
| **Validation** | Validated before execution | Fails at runtime |
| **Restart** | Restart from any top-level stage | Replay the whole run |
| **Recommendation** | Default choice for new pipelines | When Declarative is too restrictive |

## Agent Configuration

### Agent Types

```groovy
// Run on any available agent
agent any

// Run on agent with specific label
agent { label 'linux && docker' }

// Run in a Docker container
agent {
    docker {
        image 'maven:3.9-eclipse-temurin-21'
        label 'docker-capable'
        args '-v $HOME/.m2:/root/.m2'
    }
}

// Run in a Kubernetes pod
agent {
    kubernetes {
        yaml '''
        apiVersion: v1
        kind: Pod
        spec:
          containers:
          - name: maven
            image: maven:3.9
            command: ['sleep', '99d']
        '''
        // A bare docker CLI container has no daemon: add a privileged docker:dind
        // sidecar or use a daemonless builder for image builds
    }
}

// No agent (stage-level allocation)
agent none
```

### Agent Labels

Labels organize agents by capability:

| Label | Meaning |
|---|---|
| `linux` | Linux OS |
| `windows` | Windows OS |
| `docker` | Docker available |
| `gpu` | GPU available |
| `large` | High-resource node |
| `zone-a` | Specific network zone |

## Shared Libraries

Shared libraries provide reusable Groovy code across pipelines:

```
shared-library/
├── vars/
│   ├── buildApp.groovy       # Global variable (callable as buildApp())
│   └── deployApp.groovy      # Global variable
├── src/
│   └── com/myorg/
│       └── Pipeline.groovy   # Class library
└── resources/
    └── templates/            # Non-Groovy files
```

```groovy
// vars/buildApp.groovy
def call(Map config = [:]) {
    pipeline {
        agent { label config.agent ?: 'linux' }
        stages {
            stage('Build') {
                steps {
                    sh "${config.buildCommand ?: 'make build'}"
                }
            }
            stage('Test') {
                steps {
                    sh "${config.testCommand ?: 'make test'}"
                }
            }
        }
    }
}
```

```groovy
// Consumer Jenkinsfile
@Library('my-shared-library@main') _

buildApp(
    agent: 'docker',
    buildCommand: 'npm run build',
    testCommand: 'npm test'
)
```

## Credentials Management

```groovy
// Username/password
withCredentials([usernamePassword(
    credentialsId: 'dockerhub',
    usernameVariable: 'DOCKER_USER',
    passwordVariable: 'DOCKER_PASS'
)]) {
    sh 'docker login -u $DOCKER_USER -p $DOCKER_PASS'
}

// SSH key
withCredentials([sshUserPrivateKey(
    credentialsId: 'deploy-key',
    keyFileVariable: 'SSH_KEY'
)]) {
    sh 'ssh -i $SSH_KEY user@server deploy.sh'
}

// Secret text
withCredentials([string(
    credentialsId: 'api-token',
    variable: 'API_TOKEN'
)]) {
    sh 'curl -H "Authorization: Bearer $API_TOKEN" https://api.example.com'
}

// Secret file
withCredentials([file(
    credentialsId: 'kubeconfig',
    variable: 'KUBECONFIG'
)]) {
    sh 'kubectl get pods'
}
```

## Key Plugins

| Plugin | Purpose |
|---|---|
| **Pipeline** | Jenkinsfile support (Declarative + Scripted) |
| **Git** | Git SCM integration |
| **Docker Pipeline** | Docker agent and build support |
| **Kubernetes** | K8s pod-based agents |
| **Credentials Binding** | Inject credentials into builds |
| **Pipeline Graph View** | Stage visualization and restart (replaces Blue Ocean, deprecated July 2026: no more security fixes) |
| **Pipeline Utility Steps** | readJSON, writeJSON, readYaml, zip/unzip |
| **Warnings Next Generation** | Static analysis result aggregation |
| **JUnit** | Test result reporting |
| **Timestamper** | Add timestamps to console output |
| **Role Strategy** | Fine-grained RBAC |
| **Matrix Authorization** | Per-project permissions |
| **OWASP Dependency-Check** | Dependency vulnerability scanning |

## Official Vendor Sources
Cite and fetch only these domains for Jenkins; anything else needs owner vetting.
- Vendor: Jenkins project; embedded runtime: OpenJDK
- Domains: `www.jenkins.io`, `github.com/jenkinsci`, `openjdk.org`
- Key pages: https://www.jenkins.io/doc/developer/security/secrets/, https://openjdk.org/jeps/527

## Post-Quantum Cryptography (PQC)

As of 2026-12, Jenkins has no PQC setting; the controller's TLS is the JDK's JSSE, which will only negotiate hybrid `X25519MLKEM768` on JDK 27+ or 25.0.5+ (JEP 527). SSH agents, the TCP inbound agent port, and plugin/update-center signatures remain classical.

- Always terminate UI, API, and WebSocket agent traffic on a PQ-capable reverse proxy (OpenSSL 3.5+ or a cloud LB PQ policy) with TLS 1.3; that is the PQ path available today.
- Prefer WebSocket agents over the TCP agent port and SSH build agents for sensitive workloads; close the TCP port when unused.
- Never set `jdk.tls.namedGroups` to a classical-only list; on JDK 27+ or 25.0.5+ (JEP 527) it would disable the hybrid.
- Build agent images on OpenSSH 10+ / OpenSSL 3.5+ so pipeline `git`/`ssh`/`curl` steps negotiate hybrid KEX; prefer short-lived OIDC credentials over stored secrets.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources. Read `references/pqc-security.md` for the exposure inventory, proxy and JVM configuration, and verification commands.

## Reference Files

- `references/versions/lts-upgrades.md` — LTS upgrade notes 2.492 through 2.580, Java requirements
- `references/architecture.md` — Controller/agent model, plugin system, pipeline engine, distributed builds, HA configurations
- `references/best-practices.md` — Pipeline design, security hardening, shared library patterns, administration, backup/restore, upgrade strategy
- `references/diagnostics.md` — Pipeline debugging, plugin conflicts, agent connectivity, performance issues, Groovy sandbox errors
- `references/pqc-security.md` — Post-quantum exposure inventory, inherited PQC status, configuration, verification, interim hardening
- `references/encryption.md` — Storage (secrets at rest) and transport encryption, post-quantum status, actions, vendor sources
