import PropTypes from 'prop-types';
import { formatPersonDate } from './relativeActions';

const namesShown = 4;

const namesOf = (people) => {
  const names = people.filter(Boolean).map(({ name }) => name);
  const hidden = names.length - namesShown;
  return hidden > 0 ? `${names.slice(0, namesShown).join(', ')} +${hidden}` : names.join(', ');
};

function PersonFacts({ person }) {
  const { father, mother, spouses, children } = person.relatives;
  const facts = [
    ['Born', [formatPersonDate(person.birth_date), person.birth_place].filter(Boolean).join(', ') || 'unknown'],
    ['Lives in', person.city],
    ['Parents', namesOf([father, mother])],
    ['Spouse', namesOf(spouses)],
    ['Children', namesOf(children)],
  ].filter(([, value]) => value);

  return (
    <span className="person-facts">
      {facts.map(([label, value]) => (
        <span key={label}>
          <span className="person-facts-label">{label}</span> {value}
        </span>
      ))}
    </span>
  );
}

const relativeShape = PropTypes.shape({ name: PropTypes.string.isRequired });

PersonFacts.propTypes = {
  person: PropTypes.shape({
    birth_date: PropTypes.string,
    birth_place: PropTypes.string,
    city: PropTypes.string,
    relatives: PropTypes.shape({
      father: relativeShape,
      mother: relativeShape,
      spouses: PropTypes.arrayOf(relativeShape).isRequired,
      children: PropTypes.arrayOf(relativeShape).isRequired,
    }).isRequired,
  }).isRequired,
};

export default PersonFacts;
