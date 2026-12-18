
pipeline {
    agent any

    tools {
        nodejs 'nodejs'
    }

    environment {
        IMAGE_NAME     = 're-be'
        CONTAINER_NAME = 're-be'
        APP_PORT       = '3044'
        SONAR_PROJECT  = 're-be'
    }

    stages {

        stage('Checkout') {
            steps {
                git branch: 'main',
                    url: 'https://github.com/SumitWade/latest-re-be.git'
            }
        }

        stage('Install Dependencies') {
            steps {
                sh 'npm ci'
            }
        }

        stage('Code Validation') {
            steps {
                sh '''
                    node --check index.js
                    node --check app.js
                '''
            }
        }

        stage('SonarQube Analysis') {
            steps {
                script {
                    def scannerHome = tool 'sonar-scanner'

                    withSonarQubeEnv('SonarQube servers') {
                        sh """
                            ${scannerHome}/bin/sonar-scanner \
                            -Dsonar.projectKey=${SONAR_PROJECT} \
                            -Dsonar.projectName=Real-Estate-Backend \
                            -Dsonar.sources=. \
                            -Dsonar.exclusions=node_modules/**,coverage/**
                        """
                    }
                }
            }
        }

        stage('SonarQube Quality Gate') {
            steps {
                timeout(time: 5, unit: 'MINUTES') {
                    waitForQualityGate abortPipeline: true
                }
            }
        }

        stage('OWASP Dependency Check') {
            steps {
                catchError(
                    buildResult: 'SUCCESS',
                    stageResult: 'UNSTABLE'
                ) {
                    dependencyCheck(
                        odcInstallation: 'DP-Check',
                        additionalArguments: '--scan ./ --format XML --format HTML --exclude "**/node_modules/**"'
                    )

                    dependencyCheckPublisher(
                        pattern: '**/dependency-check-report.xml'
                    )
                }
            }
        }

        /*
        TEMPORARILY DISABLED:
        Trivy Filesystem Scan

        stage('Trivy Filesystem Scan') {
            steps {
                catchError(
                    buildResult: 'SUCCESS',
                    stageResult: 'UNSTABLE'
                ) {
                    sh '''
                        trivy fs \
                        --scanners vuln \
                        --exit-code 1 \
                        --severity HIGH,CRITICAL \
                        --ignore-unfixed \
                        .
                    '''
                }
            }
        }
        */

        stage('Docker Build') {
            steps {
                sh '''
                    docker build \
                    -t ${IMAGE_NAME}:${BUILD_NUMBER} \
                    -t ${IMAGE_NAME}:latest .
                '''
            }
        }

        stage('Trivy Image Scan') {
            steps {
                catchError(
                    buildResult: 'SUCCESS',
                    stageResult: 'UNSTABLE'
                ) {
                    sh '''
                        trivy image \
                        --exit-code 1 \
                        --severity HIGH,CRITICAL \
                        --ignore-unfixed \
                        ${IMAGE_NAME}:${BUILD_NUMBER}
                    '''
                }
            }
        }

        stage('Deploy to WSL') {
            steps {
                withCredentials([
                    file(
                        credentialsId: 're-be-env',
                        variable: 'ENV_FILE'
                    )
                ]) {
                    sh '''
                        docker rm -f ${CONTAINER_NAME} || true

                        docker run -d \
                          --name ${CONTAINER_NAME} \
                          --restart unless-stopped \
                          --env-file "$ENV_FILE" \
                          -p ${APP_PORT}:3044 \
                          ${IMAGE_NAME}:${BUILD_NUMBER}
                    '''
                }
            }
        }

        stage('Application Health Check') {
            steps {
                sh '''
                    sleep 10

                    curl --fail \
                    --retry 5 \
                    --retry-delay 2 \
                    http://localhost:${APP_PORT}/
                '''
            }
        }
    }

    post {
        success {
            echo 'DevSecOps pipeline completed successfully!'
            echo 'Application deployed on WSL.'
        }

        failure {
            echo 'Pipeline failed. Check the stage logs.'
        }

        always {
            echo 'DevSecOps pipeline execution finished.'
        }
    }
}
