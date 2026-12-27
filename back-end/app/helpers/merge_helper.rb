# frozen_string_literal: true

module MergeHelper
  def merge_value(field, value)
    case field
    when 'avatar'
      if value
        image_tag(url_for(value), width: MergedPerson::AVATAR_PREVIEW_SIZE, height: MergedPerson::AVATAR_PREVIEW_SIZE)
      end
    when 'father_id', 'mother_id' then Person.find_by(id: value)&.display_name
    when *Person::LINK_LISTS.map(&:to_s) then Array(value).join(', ')
    else value
    end
  end

  def merge_choice_radios(name, record, field)
    return 'same' unless record.differs?(field)

    safe_join(MergeChoices::SIDES.map do |side|
      label_tag(nil) { radio_button_tag(name, side, record.choice(field) == side) + " Keep #{side.upcase}" }
    end, ' ')
  end

  def merge_item_title(item)
    request = item.merge_couple_request
    role = if item.child? then 'Child'
           elsif request.couple_a&.man_id == item.person_a_id then 'Man'
           else 'Woman'
           end
    "#{role}: #{item.person_a&.display_name} (A) and #{item.person_b_name} (B)"
  end
end
