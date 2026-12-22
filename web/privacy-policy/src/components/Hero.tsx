import { Check } from 'lucide-react';
import { useTranslation } from 'react-i18next';

export function Hero() {
  const { t } = useTranslation();
  return (
    <div className="hero">
      <p className="overline">{t('overline')}</p>
      <h1 className="hero__title">{t('title')}</h1>
      <p className="hero__updated">
        {t('updatedLabel')}: <time>{t('updated')}</time>
      </p>
      <p className="hero__intro">{t('intro')}</p>
      <ul className="facts">
        {t('facts', { returnObjects: true }).map((fact) => (
          <li key={fact} className="fact">
            <Check size={16} aria-hidden />
            {fact}
          </li>
        ))}
      </ul>
    </div>
  );
}
