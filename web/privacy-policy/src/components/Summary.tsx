import { ArrowRight } from 'lucide-react';
import { Trans, useTranslation } from 'react-i18next';
import { dataExits } from '../policy';
import { useSpiedSection } from '../scroll-spy';

export function Summary() {
  const { t } = useTranslation();
  const ref = useSpiedSection('summary');
  return (
    <section ref={ref} id="summary" className="summary" aria-labelledby="summary-title">
      <h2 id="summary-title" className="summary__title">
        {t('summaryTitle')}
      </h2>
      <p className="summary__text">{t('summary')}</p>
      <p className="overline summary__exits-title">{t('dataExitsTitle')}</p>
      <ol className="data-exits">
        {dataExits.map((target, index) => (
          <li key={target} className="data-exit">
            <span className="data-exit__number">{String(index + 1).padStart(2, '0')}</span>
            <p className="data-exit__text">
              <Trans i18nKey={`dataExits.${target}`} />
            </p>
            <a className="data-exit__link" href={`#${target}`}>
              {t('readMore')}
              <ArrowRight size={16} aria-hidden />
            </a>
          </li>
        ))}
      </ol>
    </section>
  );
}
