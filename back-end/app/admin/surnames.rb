# frozen_string_literal: true

# Family names at a glance, and for one name: who carries it, who was born with it, who is
# connected to them, and who might be a missing parent or sibling.
ActiveAdmin.register_page 'Surnames' do
  menu label: 'Surnames', priority: 2

  action_item :recompute, only: :index, if: -> { params[:name].present? } do
    button_to 'Find possible relatives with this name', recompute_relative_suggestions_path(surname: params[:name])
  end

  action_item :all_surnames, only: :index, if: -> { params[:name].present? } do
    link_to 'All surnames', surnames_path
  end

  content title: proc { params[:name].present? ? "Surname: #{params[:name].capitalize}" : 'Surnames' } do
    if params[:name].present?
      family = Person::SurnameFamily.new(params[:name])
      relation = params[:relation].presence_in(RelativeSuggestion::RELATIONS)
      members = family.members.index_by(&:id)
      Person.where(id: members.keys).includes(:father, :mother).find_each { |person| members[person.id] = person }

      columns do
        column { panel('People') { h2 family.members.size } }
        column { panel('Carry the name') { h2 family.bearers.size } }
        column { panel('Born with it') { h2 family.born_with.size } }
        column { panel('Missing a parent') { h2 family.missing_parents.size } }
        column { panel('Suggestions to review') { h2 family.pending_suggestions.count } }
      end
      para "Spellings: #{family.variants.join(', ')}"

      panel 'Possible relatives' do
        div do
          ['All', *RelativeSuggestion::RELATIONS].each do |option|
            value = option == 'All' ? nil : option
            text_node(link_to_unless(value == relation, option.capitalize,
                                     surnames_path(name: family.stem, relation: value)))
            text_node(' ')
          end
        end
        suggestions = family.pending_suggestions.includes(:person, :candidate).order(score: :desc)
        suggestions = suggestions.where(relation:) if relation
        if suggestions.any?
          table_for suggestions do
            column(:person) { |suggestion| person_cell(suggestion.person) }
            column(:relation) { |suggestion| status_tag(suggestion.relation) }
            column(:candidate) { |suggestion| person_cell(suggestion.candidate) }
            column :score
            column(:reasons) { |suggestion| safe_join(suggestion.reasons, tag.br) }
            column(:review) { |suggestion| review_buttons(suggestion) }
          end
        else
          para 'Nothing to review. Use “Find possible relatives with this name” to look again.'
        end
      end

      people_table = proc do |people|
        table_for(people.sort_by { |person| [Person::Surname.birth_year(person) || 9999, person.display_name] }) do
          column(:person) { |person| person_cell(members.fetch(person.id, person)) }
          column :maiden_name
          column(:patronymic, &:third_name)
          column(:parents) { |person| parents_cell(members.fetch(person.id, person)) }
          column(:city)
          column('') { |person| link_to 'Edit', edit_person_path(person) }
        end
      end

      panel("Carry the name (#{family.bearers.size})") { instance_exec(family.bearers, &people_table) }
      panel("Born with the name, married into another (#{family.born_with.size})") do
        instance_exec(family.born_with, &people_table)
      end

      connections = family.connections
      panel "Connected through family (#{connections.size})" do
        table_for(connections.sort_by { |connection| [connection.relation, connection.person.display_name] }) do
          column(:person) { |connection| person_cell(connection.person) }
          column(:surname) { |connection| surname_link(connection.person.last_name) }
          column(:connection) { |connection| "#{connection.relation} of" }
          column(:relative) { |connection| person_cell(connection.relative) }
        end
      end
    else
      form action: surnames_path, method: :get do
        input type: :search, name: :name, placeholder: 'Surname, e.g. Громова'
        input type: :submit, value: 'Open'
      end

      families = Person::SurnameFamily.all
      pending = RelativeSuggestion.pending.group(:person_id).count
      table_for families do
        column(:surname) { |family| link_to family.variants.first || family.stem, surnames_path(name: family.stem) }
        column(:spellings) { |family| family.variants.drop(1).join(', ') }
        column(:people) { |family| family.members.size }
        column(:born_with_it) { |family| family.born_with.size }
        column(:missing_a_parent) { |family| family.missing_parents.size }
        column(:to_review) { |family| family.members.sum { |person| pending.fetch(person.id, 0) } }
      end
    end
  end
end
