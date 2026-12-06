pipeline {
    agent any
    options {
        skipDefaultCheckout()
        disableConcurrentBuilds()
        timestamps()
        timeout(time: 45, unit: 'MINUTES')
        buildDiscarder(logRotator(numToKeepStr: '15'))
    }
    triggers { pollSCM('H/3 * * * *') }
    environment {
        LAB = 'unisabana-devops-javierjimenez'
        SONAR_HOST_URL = 'http://unisabana-devops-javierjimenez-sonarqube:9000'
    }
    stages {
        stage('Confirmar CI en GitHub Actions') {
            steps {
                checkout scm
                script {
                    env.REVISION = sh(script: 'git rev-parse HEAD', returnStdout: true).trim()
                }
                sh 'bash scripts/verificar-ci.sh'
            }
        }
        stage('SonarQube y Quality Gate') {
            steps {
                withCredentials([
                    string(credentialsId: 'unisabana-sonar-token', variable: 'SONAR_TOKEN'),
                    string(credentialsId: 'unisabana-sonar-reporte', variable: 'SONAR_REPORT_TOKEN')
                ]) {
                    sh 'bash scripts/analizar-sonar.sh'
                }
            }
            post {
                always {
                    archiveArtifacts artifacts: 'reports/ci/security/*', allowEmptyArchive: true
                }
            }
        }
        stage('Construir imágenes') {
            steps {
                sh '''
                    set -eu
                    docker build -f Dockerfile.web -t "$LAB-web:$REVISION" .
                    docker build -f Dockerfile.services -t "$LAB-services:$REVISION" .
                '''
            }
        }
        stage('Desplegar en Kubernetes') {
            steps {
                sh 'bash scripts/desplegar.sh'
            }
            post {
                always {
                    archiveArtifacts artifacts: 'reports/cd/*', allowEmptyArchive: true
                }
            }
        }
    }
}
