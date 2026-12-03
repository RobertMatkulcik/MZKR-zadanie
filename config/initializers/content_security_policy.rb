# Content Security Policy. The application serves only its own HTML and CSS
# and uses no JavaScript, so the policy can be strict: nothing is loaded from
# other origins, scripts are disabled entirely and the pages cannot be framed.
# See https://guides.rubyonrails.org/security.html#content-security-policy-header

Rails.application.configure do
  config.content_security_policy do |policy|
    policy.default_src :self
    policy.script_src  :none
    policy.style_src   :self
    policy.img_src     :self, :data
    policy.object_src  :none
    policy.base_uri    :self
    policy.form_action :self
    policy.frame_ancestors :none
  end
end
