// Created by:
// Dr. MohammadReza Movahedin
// Nima Mosadegh
// Parham Moshashaei
// Moein Yousefinia
// Parsa Nikookalam
// Mojtaba Pour Ali Mohammadi

#include <stdio.h>
#include "platform.h"
#include "xil_printf.h"
#include "xparameters.h"
#include "xgpio.h"

#define number_of_tests 52020000

int main()
{
    init_platform();



    XGpio output_a_b, input_s;

    XGpio_Initialize(&output_a_b, XPAR_AXI_GPIO_0_DEVICE_ID);	// From now on, AXI_GPIO_0 would be referred as "output_a_b"

    XGpio_Initialize(&input_s, XPAR_AXI_GPIO_1_DEVICE_ID);	// From now on, AXI_GPIO_1 would be referred as "input_s"



    XGpio_SetDataDirection(&output_a_b, 1, 0);	// "a" on channel 1 of "AXI_GPIO_0", this is the 32-bit output of
    											// of the PS. For outputs, we have "0"s, both in the block diagram
    											// and the code as you see.

    XGpio_SetDataDirection(&output_a_b, 2, 0);	// "b" on channel 2 of "AXI_GPIO_0", another output.

    XGpio_SetDataDirection(&input_s, 1, 0xffff);// "s" on channel 1 of "AXI_GPIO_1", this is the 32-bit input of
												// of the PS. For inputs, we have "1"s, both in the block diagram
												// and the code as you see.



    print("Hello World\n\r");


    int counter = 0;

    int error = 0;


    while (1)

    {

        int a, b, s, ap, bp;

        int expA = 0xffffffff, expB = 0xffffffff, expS = 0xffffffff;

        float float_a, float_b, float_s, float_expected_s;


        if ( counter < number_of_tests )
        {
        	// Creating random outputs, inputed to our floating point adder, which are "a", "b". Then the expected result
        	// is calculated. The input and output exponents are then checked, not to be invalid:
        	while (expA == 0xffffffff || expB == 0xffffffff || expS == 0xffffffff)
        	{
        		// Creating the "a" and "b" inputs of the module:
				a = rand();
				b = rand();
				// Extracting the exponents:
				expA = (a << 1) >> 24;
				expB = (b << 1) >> 24;

				// Creating the expected "s" output of the module:
				float_a = *(float *)(& a);
				float_b = *(float *)(& b);
				float_expected_s = float_a + float_b;
				// Extracting the exponent:
				expS = ((*(int *)(& float_expected_s)) << 1) >> 24;

        	}

            // Giving the randomly generated inputs for our module and getting its output to be checked:
            XGpio_DiscreteWrite(&output_a_b, 1, a);	// Writing "a" on channel 1 (AXI_GPIO_0)
            XGpio_DiscreteWrite(&output_a_b, 2, b);	// Writing "b" on channel 2 (AXI_GPIO_0)
            s = XGpio_DiscreteRead(&input_s, 1);	// Reading "s" on channel 1 (AXI_GPIO_1)
            float_s = *(float *)(& s);

            // Checking the modules output "c", with "expected_c":
            if(float_s!=float_expected_s)
            {
                printf("Wrong! a=%d  b=%d s=%d expected_s=%d \n\r", a, b, s, *(int *)(& float_expected_s));
                printf("expA = %d  expB = %d",expA,expB);
                error++;
            }

            counter++;

            if (counter%10000000 == 0)
            {
            	printf("Number of verified test vectors 'till now: %d \n",counter);
            }

        }
        else if (counter==number_of_tests)
        {
            printf("\nDone! Number of errors in %d test vectors: %d \n\r", counter, error);
            counter++;	// Not to get back into the loop again!
        }


    }

    cleanup_platform();
    return 0;
}


