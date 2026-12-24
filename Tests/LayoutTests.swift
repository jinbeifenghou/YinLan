import CoreGraphics
import Foundation
@main struct LayoutTests {
    static func main(){
        for width:CGFloat in [1280,1440,1920,2560,3840,5120] {
            let plain = Layout(width:width,rightArea:nil)
            precondition(plain.spacer == min(4980,width-38))
        }
        precondition(Layout(width:1512,rightArea:663.5).spacer == 625)
        precondition(Layout(width:1728,rightArea:768).spacer == 730)
        let arrow = CGRect(x:1100,y:949,width:32,height:33)
        let left = CGRect(x:1083,y:949,width:17,height:33)
        precondition(Layout.adjacentLeft(left,of:arrow))
        precondition(!Layout.adjacentLeft(left.offsetBy(dx:49,dy:0),of:arrow))
        precondition(!Layout.adjacentLeft(left.offsetBy(dx:-24,dy:0),of:arrow))
        precondition(!Layout.adjacentLeft(left.offsetBy(dx:0,dy:33),of:arrow))
        print("12 layout checks passed")
    }
}
