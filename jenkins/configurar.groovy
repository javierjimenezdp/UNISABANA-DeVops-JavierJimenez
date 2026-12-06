import com.cloudbees.plugins.credentials.CredentialsScope
import com.cloudbees.plugins.credentials.SystemCredentialsProvider
import com.cloudbees.plugins.credentials.domains.Domain
import hudson.plugins.git.GitSCM
import hudson.security.FullControlOnceLoggedInAuthorizationStrategy
import hudson.security.HudsonPrivateSecurityRealm
import hudson.util.Secret
import jenkins.model.Jenkins
import org.jenkinsci.plugins.plaincredentials.impl.StringCredentialsImpl
import org.jenkinsci.plugins.workflow.cps.CpsScmFlowDefinition
import org.jenkinsci.plugins.workflow.job.WorkflowJob

def instance = Jenkins.get()
def project = 'UNISABANA-DeVops-JavierJimenez'
def realm = instance.getSecurityRealm()
if (!(realm instanceof HudsonPrivateSecurityRealm)) {
    realm = new HudsonPrivateSecurityRealm(false)
    instance.setSecurityRealm(realm)
}
if (hudson.model.User.getById('laboratorio', false) == null) {
    realm.createAccount('laboratorio', new File('/run/secrets/jenkins_password').text.trim())
}
def authorization = new FullControlOnceLoggedInAuthorizationStrategy()
authorization.setAllowAnonymousRead(false)
instance.setAuthorizationStrategy(authorization)
instance.setNumExecutors(1)

def store = SystemCredentialsProvider.getInstance().getStore()
def domain = Domain.global()
[
    'unisabana-sonar-token': 'sonar_token',
    'unisabana-sonar-reporte': 'sonar_report_token'
].each { id, file ->
    def credential = new StringCredentialsImpl(CredentialsScope.GLOBAL, id,
        'SonarQube', Secret.fromString(new File('/run/secrets/' + file).text.trim()))
    def current = store.getCredentials(domain).find { it.id == credential.id }
    if (current) {
        store.updateCredentials(domain, current, credential)
    } else {
        store.addCredentials(domain, credential)
    }
}

def job = instance.getItem(project)
if (job == null) {
    job = instance.createProject(WorkflowJob, project)
    def scm = new GitSCM('https://github.com/javierjimenezdp/' + project + '.git')
    scm.getBranches().get(0).setName('*/main')
    def definition = new CpsScmFlowDefinition(scm, 'Jenkinsfile')
    definition.setLightweight(true)
    job.setDefinition(definition)
    job.save()
}
instance.save()
