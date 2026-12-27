# frozen_string_literal: true

class Snapshot
  def people
    @people ||= Person.includes(:father, :mother, avatar_attachment: :blob).order(:id).to_a
  end

  def as_json(*)
    uuids = people.to_h { |person| [person.id, person.uuid] }
    {
      people: people.map { |person| person.decorate.attributes.merge(avatar_checksum: person.avatar_checksum) },
      couples: Couple.order(:id).map { |couple| couple_json(couple, uuids) }
    }
  end

  private

  def couple_json(couple, uuids)
    { id: couple.uuid, man_id: uuids[couple.man_id], woman_id: uuids[couple.woman_id],
      **couple.slice(:start_date, :end_date, :man_position, :woman_position).symbolize_keys }
  end
end
