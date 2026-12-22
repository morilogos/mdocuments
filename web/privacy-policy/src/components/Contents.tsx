import { useTranslation } from 'react-i18next';
import { sections } from '../policy';
import { useActiveSection } from '../scroll-spy';

export function Contents() {
  const { t } = useTranslation();
  const activeId = useActiveSection();
  const entries = [
    { id: 'summary', title: t('summaryTitle') },
    ...sections.map(({ id }) => ({ id, title: t(`sections.${id}.title`) })),
    { id: 'contact', title: t('contactTitle') },
  ];

  return (
    <nav className="contents" aria-label={t('contents')}>
      <p className="overline contents__title">{t('contents')}</p>
      <ol className="contents__list">
        {entries.map((entry) => (
          <li key={entry.id}>
            <a
              className="contents__link"
              href={`#${entry.id}`}
              aria-current={entry.id === activeId ? 'location' : undefined}
            >
              {entry.title}
            </a>
          </li>
        ))}
      </ol>
    </nav>
  );
}
