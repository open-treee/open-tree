# frozen_string_literal: true

# What is missing in the tree, with a link to each list to work through.
ActiveAdmin.register_page 'Tree Overview' do
  menu label: 'Tree overview', priority: 1

  content title: 'Tree overview' do
    people = Person.not_deleted
    gaps = {
      'Without both parents' => [people.where(father_id: nil, mother_id: nil), :without_parents],
      'Without a father' => [people.where(father_id: nil), :without_father],
      'Without a mother' => [people.where(mother_id: nil), :without_mother],
      'Without gender' => [people.where(gender: nil), :without_gender],
      'Without a last name' => [people.where(last_name: [nil, '']), :without_last_name],
      'First name unknown' => [people.where(first_name: Person::UNKNOWN_FIRST_NAME), :unknown_first_name],
      'Without a birth date' => [people.where(birth_date: [nil, '']), :without_birth_date]
    }

    columns do
      column { panel('People') { h2 people.count } }
      column { panel('Couples') { h2 Couple.count } }
      column do
        panel('Suggestions to review') do
          h2 link_to(RelativeSuggestion.pending.count, relative_suggestions_path)
        end
      end
      column { panel('Jobs running') { h2 link_to(JobRun.running.count, background_jobs_path(scope: :running)) } }
    end

    columns do
      column do
        panel 'Gaps to fill' do
          table_for gaps.to_a do
            column(:gap, &:first)
            column(:people) { |(_label, (scope, name))| link_to scope.count, people_path(scope: name) }
          end
        end
      end

      column do
        panel 'Largest families' do
          table_for Person::SurnameFamily.all(people.to_a).first(15) do
            column(:surname) { |family| link_to family.variants.first || family.stem, surnames_path(name: family.stem) }
            column(:people) { |family| family.members.size }
            column(:missing_a_parent) { |family| family.missing_parents.size }
          end
          para link_to('All surnames', surnames_path)
        end
      end

      column do
        panel 'Recent background jobs' do
          table_for JobRun.order(id: :desc).limit(8) do
            column(:job) { |run| link_to run.job_class, background_job_path(run) }
            column(:status) { |run| job_status_tag(run) }
            column('Queued') { |run| "#{time_ago_in_words(run.created_at)} ago" }
          end
        end
      end
    end
  end
end
