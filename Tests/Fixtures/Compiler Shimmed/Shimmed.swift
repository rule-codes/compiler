import Compiler_Mapped_Shims
import Compiler_Unmapped_Shims

public func shimmed() -> Int32 { compiler_mapped() + compiler_unmapped() }
