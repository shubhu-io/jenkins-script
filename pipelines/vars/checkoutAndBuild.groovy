// Shared Library: checkoutAndBuild.groovy
// Place this in vars/ directory of your shared library repository
//
// Usage:
//   @Library('my-shared-lib') _
//   checkoutAndBuild(
//       repo: 'https://github.com/org/repo.git',
//       branch: 'main',
//       buildTool: 'maven',       // maven | gradle | npm | docker
//       buildArgs: '-DskipTests',
//       dockerImage: 'myapp',    // optional: build Docker image
//       dockerRegistry: 'registry.example.com'
//   )

def call(Map config = [:]) {
    def defaults = [
        repo: '',
        branch: 'main',
        buildTool: 'maven',
        buildArgs: '',
        dockerImage: '',
        dockerRegistry: '',
        credentialsId: 'git-credentials'
    ]

    def cfg = defaults + config

    if (!cfg.repo) {
        error "Repository URL is required"
    }

    def result = [:]

    // Checkout
    stage('Checkout') {
        checkout([
            $class: 'GitSCM',
            branches: [[name: cfg.branch]],
            userRemoteConfigs: [[
                url: cfg.repo,
                credentialsId: cfg.credentialsId
            ]]
        ])
        result.commit = sh(script: 'git rev-parse --short HEAD', returnStdout: true).trim()
        result.branch = cfg.branch
        echo "Checked out ${cfg.branch}@${result.commit}"
    }

    // Build
    stage('Build') {
        switch (cfg.buildTool) {
            case 'maven':
                sh "mvn clean package ${cfg.buildArgs}"
                break
            case 'gradle':
                sh "./gradlew clean build ${cfg.buildArgs}"
                break
            case 'npm':
                sh """
                    npm ci
                    npm run build ${cfg.buildArgs}
                """
                break
            case 'docker':
                def imageTag = cfg.dockerImage ?
                    "${cfg.dockerRegistry}/${cfg.dockerImage}:${result.commit}" :
                    "app:${result.commit}"
                docker.build(imageTag, cfg.buildArgs ?: '.')
                result.imageTag = imageTag
                break
            default:
                error "Unknown build tool: ${cfg.buildTool}"
        }
    }

    // Test
    stage('Test') {
        switch (cfg.buildTool) {
            case 'maven':
                sh 'mvn test'
                junit '**/target/surefire-reports/*.xml'
                jacoco(execPattern: '**/target/jacoco.exec')
                break
            case 'gradle':
                sh './gradlew test'
                junit '**/build/test-results/test/*.xml'
                break
            case 'npm':
                sh 'npm test'
                junit 'test-results/**/*.xml'
                break
            case 'docker':
                echo 'Docker build — skipping unit tests'
                break
        }
    }

    // Push Docker image
    if (cfg.dockerImage && cfg.dockerRegistry && cfg.buildTool == 'docker') {
        stage('Push Image') {
            docker.withRegistry("https://${cfg.dockerRegistry}", 'docker-registry-creds') {
                docker.image(result.imageTag).push()
                docker.image(result.imageTag).push('latest')
            }
        }
    }

    result.success = true
    return result
}
