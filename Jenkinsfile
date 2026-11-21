
pipeline {
    agent any

    options {
        timestamps()
        disableConcurrentBuilds()
    }

    environment {
        JAVA_HOME = '/usr/lib/jvm/java-17-openjdk-amd64'
        MAVEN_HOME = '/opt/apache-maven-3.9.9'
        PATH = '/opt/apache-maven-3.9.9/bin:/usr/lib/jvm/java-17-openjdk-amd64/bin:/usr/bin:/usr/local/bin:/bin'
    }

    stages {

        stage('Git Checkout') {
            steps {
                echo 'Checking out SpringERP source code'
                checkout scm
                sh 'git rev-parse --short HEAD'
            }
        }

        stage('Verify Project Structure') {
            steps {
                sh 'test -f backend/pom.xml'
                sh 'test -f frontend/package.json'
                echo 'Backend and frontend project files found.'
            }
        }

        stage('Prepare Maven Configuration') {
            steps {
                dir('backend') {
                    sh '''
                        if [ -f .mvn/maven.config ]; then
                            sed -i '/^-Djava.home=/d' .mvn/maven.config
                        fi
                    '''
                }
            }
        }

        stage('Backend Build') {
            steps {
                dir('backend') {
                    sh 'java -version'
                    sh 'mvn -version'
                    sh 'mvn -B clean verify'
                }
            }
        }

        stage('Publish Backend Test Results') {
            steps {
                junit(
                    testResults: 'backend/target/surefire-reports/*.xml',
                    allowEmptyResults: true
                )
            }
        }

        stage('Archive Backend Artifact') {
            steps {
                archiveArtifacts(
                    artifacts: 'backend/target/*.jar',
                    fingerprint: true
                )
                echo 'Backend JAR archived.'
            }
        }

        stage('Install Frontend Dependencies') {
            steps {
                dir('frontend') {
                    sh 'node --version'
                    sh 'npm --version'
                    sh 'npm ci'
                }
            }
        }

        stage('Frontend Tests') {
            steps {
                dir('frontend') {
                    sh 'npm test -- --reporter=default'
                }
            }
        }

        stage('Frontend Code Quality') {
            steps {
                dir('frontend') {
                    sh 'npm run lint'
                }
            }
        }

        stage('Frontend Production Build') {
            steps {
                dir('frontend') {
                    withEnv(['VITE_API_BASE_URL=/api/v1']) {
                        sh 'npm run build'
                    }
                }
            }
        }

        stage('Archive Frontend Artifact') {
            steps {
                archiveArtifacts(
                    artifacts: 'frontend/dist/**',
                    fingerprint: true
                )
                echo 'Frontend production files archived.'
            }
        }

        stage('Deploy Application') {
            steps {
                echo 'Starting SpringERP deployment'

                sh '''
                    sudo -n /usr/local/sbin/deploy-spring-erp \
                        "$WORKSPACE" "$BUILD_NUMBER"
                '''

                echo 'SpringERP deployment completed.'
            }
        }
    }

    post {
        success {
            echo 'SpringERP CI/CD Pipeline completed successfully!'
        }

        failure {
            echo 'SpringERP CI/CD Pipeline failed. Check the failed stage.'
        }

        always {
            echo 'Pipeline execution finished.'
        }
    }
}
