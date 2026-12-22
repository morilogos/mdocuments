import { useTranslation } from 'react-i18next';
import { BrandMark } from './BrandMark';
import { LanguageSwitch } from './LanguageSwitch';

export function TopBar() {
  const { t } = useTranslation();
  return (
    <header className="top-bar">
      <div className="top-bar__inner">
        <a className="brand" href="#top">
          <BrandMark />
          <span className="brand__name">MDocuments</span>
          <span className="brand__caption">{t('brandCaption')}</span>
        </a>
        <LanguageSwitch />
      </div>
    </header>
  );
}
