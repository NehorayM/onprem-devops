# GitLab bootstrap for the on-prem project. Idempotent: safe to run again.
# Run on the gitlab VM:  sudo docker exec -i gitlab gitlab-rails runner - < gitlab-bootstrap.rb
# Creates no passwords or tokens.

admin = User.find_by_username!('root')

# Instance settings
s = ApplicationSetting.current
s.update!(signup_enabled: false, default_branch_name: 'main')
puts "settings: signup_enabled=#{s.signup_enabled} default_branch_name=#{s.default_branch_name}"

group = Group.find_by_full_path('do30') or raise('group do30 not found')

# Repos requested by Nehoray, with what they map to in docs/plan.md
REPOS = {
  'application' => 'Chess App: code, tests, Dockerfile, Helm chart (plan: chess-app)',
  'argo'        => 'GitOps repo watched by Argo CD, one folder per environment (plan: gitops)',
  'terraform'   => 'Terraform code; state in GitLab HTTP backend',
  'system'      => 'System team: Ansible, Kolla-Ansible config, switch, ESXi, docs (plan: infra-ansible)',
}

REPOS.each do |path, desc|
  project = Project.find_by_full_path("do30/#{path}")
  unless project
    project = Projects::CreateService.new(admin,
      name: path, path: path, namespace_id: group.id, description: desc,
      visibility_level: Gitlab::VisibilityLevel::PRIVATE,
      initialize_with_readme: true, default_branch: 'main').execute
    raise "create #{path} failed: #{project.errors.full_messages.join(', ')}" unless project.persisted?
  end

  # main: nobody pushes directly, Maintainers merge (GitLab Flow from the plan)
  pb = project.protected_branches.find_by(name: 'main')
  pb&.destroy
  ProtectedBranches::CreateService.new(project, admin,
    name: 'main',
    push_access_levels_attributes: [{ access_level: Gitlab::Access::NO_ACCESS }],
    merge_access_levels_attributes: [{ access_level: Gitlab::Access::MAINTAINER }],
    allow_force_push: false).execute

  project.update!(only_allow_merge_if_all_discussions_are_resolved: true,
                  remove_source_branch_after_merge: true)
  puts "repo: #{project.full_path} default_branch=#{project.default_branch} protected=#{project.protected_branches.pluck(:name).join(',')}"
end
