import logoMobile from "assets/images/logo/logo-mobile.png";
import logoLaptop from "assets/images/logo/logo-laptop.png";
import logoDesktop from "assets/images/logo/logo-desktop.png";

import s from "./Logo.module.css";

const Logo = () => {
  return (
    <img
      className={s.logo}
      src={logoMobile}
      srcSet={`
    ${logoMobile} 51w,
    ${logoLaptop} 70w,
    ${logoDesktop} 80w`}
      sizes="
    (max-width: 1439px) 51px,
    (max-width: 1919px) 70px,
    80px"
      alt="C.A.T. logo"
    />
  );
};

export default Logo;
