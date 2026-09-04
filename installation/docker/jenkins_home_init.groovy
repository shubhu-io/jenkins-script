import jenkins.model.*
import hudson.security.*

def instance = Jenkins.getInstance()

def hudsonRealm = new HudsonPrivateSecurityRealm(false)
hudsonRealm.createAccount("admin", "admin")
instance.setSecurityRealm(hudsonRealm)

def strategy = new FullControlOnceLoggedInAuthorizationStrategy()
strategy.setDisableAnonymousReadAccess(true)
instance.setAuthorizationStrategy(strategy)

instance.save()

println "Jenkins admin user configured: admin / admin"
println "CHANGE THIS PASSWORD IN PRODUCTION!"
