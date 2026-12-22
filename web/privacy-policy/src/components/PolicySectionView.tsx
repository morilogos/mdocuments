import { Trans, useTranslation } from 'react-i18next';
import type { sections } from '../policy';
import { useSpiedSection } from '../scroll-spy';

interface PolicySectionViewProps {
  readonly section: (typeof sections)[number];
}

export function PolicySectionView({ section: { id, icon: Icon } }: PolicySectionViewProps) {
  const { t } = useTranslation();
  const ref = useSpiedSection(id);
  const blocks: readonly { text?: string; items?: readonly string[] }[] = t(`sections.${id}.blocks`, {
    returnObjects: true,
  });
  const titleId = `${id}-title`;

  return (
    <section ref={ref} id={id} className="policy-section" aria-labelledby={titleId}>
      <div className="policy-section__header">
        <span className="policy-section__icon">
          <Icon size={20} strokeWidth={1.8} aria-hidden />
        </span>
        <h2 id={titleId} className="policy-section__title">
          {t(`sections.${id}.title`)}
        </h2>
      </div>
      <div className="policy-section__body">
        {blocks.map((block, index) =>
          block.items ? (
            <ul key={index} className="policy-list">
              {block.items.map((item) => (
                <li key={item}>
                  <Trans defaults={item} />
                </li>
              ))}
            </ul>
          ) : (
            <p key={index}>
              <Trans defaults={block.text} />
            </p>
          ),
        )}
      </div>
    </section>
  );
}
