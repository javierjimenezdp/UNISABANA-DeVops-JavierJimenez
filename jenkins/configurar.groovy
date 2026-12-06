import com.cloudbees.plugins.credentials.CredentialsScope
import com.cloudbees.plugins.credentials.SystemCredentialsProvider
import com.cloudbees.plugins.credentials.domains.Domain
import hudson.plugins.git.GitSCM
import hudson.security.FullControlOnceLoggedInAuthorizationStrategy
import hudson.security.HudsonPrivateSecurityRealm
import hudson.triggers.SCMTrigger
import hudson.util.Secret
import jenkins.model.Jenkins
import org.jenkinsci.plugins.plaincredentials.impl.StringCredentialsImpl
import org.jenkinsci.plugins.workflow.cps.CpsScmFlowDefinition
import org.jenkinsci.plugins.workflow.job.WorkflowJob
import org.jenkinsci.plugins.workflow.job.properties.PipelineTriggersJobProperty

def instance = Jenkins.get()
def project = 'UNISABANA-DeVops-JavierJimenez'
def realm = instance.getSecurityRealm()
if (!(realm instanceof HudsonPrivateSecurityRealm)) {
    realm = new HudsonPrivateSecurityRealm(false)
    realm.createAccount('laboratorio', new File('/run/secrets/jenkins_password').text.trim())
    instance.setSecurityRealm(realm)
}
def authorization = new FullControlOnceLoggedInAuthorizationStrategy()
authorization.setAllowAnonymousRead(false)
instance.setAuthorizationStrategy(authorization)
instance.setNumExecutors(1)

def store = SystemCredentialsProvider.getInstance().getStore()
def domain = Domain.global()
def credential = new StringCredentialsImpl(CredentialsScope.GLOBAL, 'unisabana-sonar-token',
    'Token del proyecto SonarQube', Secret.fromString(new File('/run/secrets/sonar_token').text.trim()))
def current = store.getCredentials(domain).find { it.id == credential.id }
if (current) {
    store.updateCredentials(domain, current, credential)
} else {
    store.addCredentials(domain, credential)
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
