import PropTypes from 'prop-types';
import { formatPersonDate, isDeceased } from './relativeActions';

const valueOrDash = (value) => (value === null || value === undefined || value === '' ? '—' : value);
const yesNo = (value) => (value ? 'Yes' : 'No');
const externalLink = (url) => <a key={url} href={url} target="_blank" rel="noreferrer">{url}</a>;
const links = (urls) => (urls?.length ? urls.map(externalLink) : '—');

// The selected person's details in the sidebar, read-only.
function PersonDetailsList({ person }) {
  const rows = [
    ['First name', valueOrDash(person.first_name)],
    ['Last name', valueOrDash(person.last_name)],
    ['Patronymic', valueOrDash(person.third_name)],
    ['Birth date', valueOrDash(person.birth_date)],
    ['Birthplace', valueOrDash(person.birth_place)],
    ...(person.baptism_date ? [['Baptism date', formatPersonDate(person.baptism_date)]] : []),
    ...(person.baptism_place ? [['Baptism place', person.baptism_place]] : []),
    ...(person.godparents?.length
      ? [['Godparents', person.godparents.map(({ name }) => name).join(', ')]]
      : []),
    ['End date', valueOrDash(person.end_date)],
    ['City', valueOrDash(person.city)],
    ['Phone', person.phone ? <a href={`tel:${person.phone}`}>{person.phone}</a> : '—'],
    ['Instagram', links(person.instagram_urls)],
    ['Facebook', links(person.facebook_urls)],
    ['Odnoklassniki', links(person.odnoklassniki_urls)],
    ['Telegram', person.telegram_url ? externalLink(person.telegram_url) : '—'],
    ['Deceased', yesNo(isDeceased(person))],
    ['Adopted', yesNo(person.adopted)],
    ['Native', typeof person.native === 'boolean' ? yesNo(person.native) : '—'],
  ];

  return (
    <dl className="selected-person-details">
      {rows.map(([label, value]) => (
        <div key={label}>
          <dt>{label}</dt>
          <dd>{value}</dd>
        </div>
      ))}
    </dl>
  );
}

PersonDetailsList.propTypes = {
  person: PropTypes.object.isRequired,
};

export default PersonDetailsList;
