const dateFormat = { year: 'numeric', month: 'long', day: 'numeric' };

export const addedOn = ({ created_at: createdAt }) => `Added ${new Date(createdAt).toLocaleDateString(undefined, dateFormat)}`;
