import { Mail } from 'lucide-react';
import { useTranslation } from 'react-i18next';
import { contactEmail } from '../policy';
import { useSpiedSection } from '../scroll-spy';

export function ContactCard() {
  const { t } = useTranslation();
  const ref = useSpiedSection('contact');
  return (
    <section ref={ref} id="contact" className="contact" aria-labelledby="contact-title">
      <h2 id="contact-title" className="contact__title">
        {t('contactTitle')}
      </h2>
      <p className="contact__body">{t('contactBody')}</p>
      <a className="contact__button" href={`mailto:${contactEmail}`}>
        <Mail size={18} aria-hidden />
        {contactEmail}
      </a>
    </section>
  );
}
