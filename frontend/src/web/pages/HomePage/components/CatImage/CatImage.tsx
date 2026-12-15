import catMobile from "assets/images/cat/cat-mobile.png";
import catTablet from "assets/images/cat/cat-tablet.png";
import catLaptop from "assets/images/cat/cat-laptop.png";
import catDesktop from "assets/images/cat/cat-desktop.png";

interface Props {
  className?: string;
}

const CatImage = ({ className }: Props) => {
  return (
    <img
      className={className}
      src={catMobile}
      srcSet={`
    ${catMobile} 328w,
    ${catTablet} 465w,
    ${catLaptop} 651w,
    ${catDesktop} 708w`}
      sizes="
    (max-width: 767px) 328px,
    (max-width: 1439px) 465px,
    (max-width: 1919px) 651px,
    708px"
      alt="Screaming cat holds on to Earth on fire"
    />
  );
};

export default CatImage;
